# T2 protocol coverage (round 2, upstream 52baeae)

Non-test .rs modules; [x]=surface transcribed (types/constants/pure logic/entry points), deep STUBs noted in module headers.


## protocol (70 modules) -> codex_ids/config_types/models/approvals/protocol_types/openai_models (r1) + codex_protocol_auxiliary_types (r2)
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

## rollout (32 modules) -> codex_rollout (r1) + codex_rollout_filesystem/codex_state_db (r2)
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

## Depth round 2 (T2 continuation, 2026-12-23; transcription only)

All 17 STUB lines cleared (grep STUB in *.ml: 0 markers, one prose
mention). +8,032 insertions / -133 across 8 files; protocol library
10,084 -> 17,983 lines .ml. `dune build -j 2
occx/lib/protocol/codex_protocol.cma` OK (only sanity run, per hard
rule; no tests, no network, no debugging).

- codex_models: typed InternalChatMessageMetadataPassthrough with
  skip_serializing/skip_deserializing replay rules +
  ContentItemKind/Namespace/Provenance/Metadata (legacy stored
  fallback), ExecutedToolCall (+bounds constants), ManagedFileSystem-
  Permissions + FileSystemSandboxEntry/FileSystemPath/SpecialPath
  (inherited-metadata validation, unknown-token forward compat),
  FileSystemPermissions (legacy {read,write} wire + deny-unknown),
  NetworkPermissions, AdditionalPermissionProfile, SandboxEnforcement,
  ConfigurationReasoning; PermissionProfile file_system/network typed.
- codex_approvals: ParsedCommand typed (4 variants), ExecApproval
  additional_permissions/parsed_cmd typed.
- codex_protocol_types: PlanType (23 variants + family helpers) +
  ProviderAccount; SanitizedGitUrl (helper-prefix peel, ssh git-user
  preservation, SCP/IPv6, malformed -> None on rollout decode);
  SelectedCapabilityRoot/EnvironmentCapabilityRoots split-collect;
  CyberAccessProgram; TurnAttribution; legacy sandbox_policy ->
  PermissionProfile normalization applied on TurnContextItem decode
  (workspace-write template, protected .git/.agents/.codex/.aws);
  all 88 EventMsg variants typed (65 generated payload records from
  upstream struct fields, scalar fields typed, nested upstream
  structs/enums as named J.t fields, unknown fields in extra;
  serde(skip) NetworkApprovalResolved/PermissionReplyError as
  in-process constructors; Raw_event only for unknown future tags).
  NOTE: CONTRACT.md section 1 Raw_event rule ratification is the
  integrator's call; this round typed the long tail per task.
- codex_openai_models: ModelMessages tree (32 structs incl.
  guardian_v2/plugins/memento_v2/incremental_tools), GuardianModel-
  Policy (review-mode/scoring/scope classification), ModelAccess-
  Programs (unknown-program detection, Daybreak select logic),
  ModelInfoUpgrade, remaining ModelInfo catalog fields typed,
  legacy base_instructions mirror.
- codex_history: retained_context.rs full state machine (bounding
  8/16KiB/64KiB, eviction by acceptance order, heartbeat dedupe,
  inherited adoption, record/restore/rollback/retain, sender
  deliveries, source revision restore, checkpoint JSON),
  retained_source/sender_user_messages/heartbeat parse typed.
- codex_protocol_auxiliary_types: permissions path-policy engine (resolved
  entries, deepest-root + deny>write>read precedence, deny-read
  roots/globs fail-closed, metadata write denial, full-disk
  read/write, readable/writable/unreadable roots, materialize
  project roots, legacy conversion) + permission_profile_
  intersection (external/platform-default/project-roots/glob/tmpdir
  rejections with upstream wording, network AND, shared minimal/
  tmpdir, deny union, inherited-metadata boundaries); protected
  metadata names fixed to include .aws (exact match); items display
  + CodexErr wording/retryability tables.
- codex_rollout_filesystem: compression worker pass (maintenance lock,
  6h run-marker cooldown + publish, stale locked-temp cleanup,
  archived->sessions scan, 7d cold eligibility, outcome stats,
  5h budget) + compression/persistence/sqlite/read metrics as data
  records (metric names/tags verbatim, FNV-1a 1% sampling, turn
  measurement state machine, zstd failure classification);
  trigger tag fixed to upstream startup/rpc.
- codex_state_db: goals CRUD/accounting/deferrals, logs
  insert/query/feedback/max/prune, log_db default filter + bounded
  queue writer, memories stage1 outputs + jobs claim/lease/retry
  protocol + phase2 consolidation + startup claims, backfill,
  thread spawn edges/sections/projects/read receipts, NFS
  detect/migrate, corruption backup, incremental-vacuum
  reclamation, telemetry records.

Reuse (iron rule): engine patterns only from ococ (sqlite3/zstd CLI
child, hex-literal SQL, JSON value shape, SHA-384); every surface
with codex semantics re-transcribed from upstream; no dune
dependency on ococ library. Module headers note upstream paths.

Remaining long tail (not STUB-marked, honest list): nested EventMsg
payload structs/enums still J.t in named fields (their codecs belong
to owning modules); permissions Windows convention/glob + enforcement
projection (bwrap/seatbelt plans) + symlink canonicalization depth;
memories.rs claim nuances beyond the jobs protocol (phase2 selection
snapshot diffing); items/display full rendering; error.rs full
CodexErr payload taxonomy; compression true async concurrency
(sequential batches of the same outcomes); guardian node-repl
connector table approximated by name; PersistentCostBudget number
fields typed as source text. None verified beyond compile sanity
(hard rule until 2026-12-24 07:36 CST).

## Precision round (T2 long tail, 2026-12-23; history/rollout/state)

+2,981 insertions / -206 across 3 files; protocol library
17,983 -> 20,758 lines .ml. `dune build -j 2
occx/lib/protocol/codex_protocol.cma` OK (only sanity run, per hard
rule; no tests, no network, no debugging).

Cleared registered precision items:
- history: ModelFacingId/ResponseItemId allocation codecs (untagged
  Text|Generated, sibling id_allocation wire shape, with_generation_
  prefix, admitted-input namespace), ContextWindowId (Text UUIDv7
  parse/validated, Generated salt=window allocation), ThreadContextIds
  Uuid allocator + request_ids UUIDv5 (SHA-1 engine carried from ococ
  lib/project_id.ml), CompactionResumeMetadata full typed shape with
  verbatim skip rules (spawn grant/dynamic-tools snapshot/previous
  turn settings/rejected audio BTreeSet), resume/multi_agent_version_
  from_items fold order, latest_dynamic_tools (owned snapshot scan +
  meta fallback) and latest_disabled_plugin_ids (owned settings >
  latest turn_context only), RetainedSource typed codecs
  {id:{message_id,turn_id,role},revision,complete} (+ early raw view
  fixed to nested role / Generated revision), SenderUserMessages
  codecs, GuardianRetainedOmissions + GuardianHistoryCheckpoint
  envelope codecs (flattened ItemPayload + guardian_metadata),
  CompactionCheckpoint latest/from_item/is_usable/is_compatible
  (malformed stays visible), RetainedContextEvent typed wire codecs +
  delivered-assistant rollout rewrite/inverse (code-mode markers,
  unavailable notice), record_assistant_message full dedupe/empty/
  inherited semantics + has_omitted_assistant_messages,
  ReconciledRetainedContext (recovery, missing record never cleared,
  heartbeat coalescing per scope, latest turn, unmatched filter),
  next_model_id_ordinals full fold (allocation provenance only --
  trailing-digit heuristic superseded; session_meta/compacted window,
  replacement+guardian envelopes, retained max_source_ordinal,
  inter-agent, wrapping) + stamp_item_ordinals writing
  next_item_ordinal, initial_context_ids resumed-window scan.
- rollout images: ImageRepresentation accepts/inline_parts/fallback
  (unavailable PNG data URL verbatim), valid_digest/valid_image_mime,
  Image envelope {pointer?,digest,prefix,dimensions?} + token/parse
  ("invalid rollout image reference"), typed-slot traversal by shape
  (response/compacted replacement+guardian/event/turn-item slots,
  image_replay_sources ReplaySource), encode (reference/fallback
  slots -> envelope + fallback, unparseable kept), decode (discard
  untrusted first, pointer resolves only against typed slots),
  UnavailableRolloutImages replace_in_rollout (annotated user-message
  rewrite with kinds/metadata, function/turn/dynamic placeholders,
  base64 -> "", replay-source retain, user-event images/details/order
  retain + unavailable notice).
- state memories: upstream SQL verbatim -- job kinds
  memory_stage1/memory_consolidate_global (was stage1/phase2_global),
  status done/error, claim upsert guards (running cap, lease/retry/
  retry-remaining with watermark-advance reset, precise skip
  outcomes), stage1 succeeded/no-output/failed, enqueue watermark
  upsert (+1 when not advancing), phase2 claim (retry/cooldown 6h/
  running), heartbeat, succeeded selection snapshot rewrite +
  consolidation_progress, failed/if_unowned, list_for_global (blank
  filter + enabled-thread hydration, limit after filter), prune
  (unselected, coalesce recency, stalest first), phase2 input
  selection (usage ranking, 512 paging, exact snapshot re-fetch,
  thread_id ASC), polluted = threads.memory_mode update in state DB
  + conditional enqueue, delete_thread_memory, startup claim scan
  (archived/preview/memory_mode/age+idle window/allowed sources),
  record usage count, clear (consolidation_progress reset),
  memory_versions v1/v2 isolation (clear/delete cover existing v2
  only) + memory_readiness max_consolidated_thread_count.
  Stage1Output gained rollout_path/cwd/git_branch hydration.
  NOTE: memories function signatures changed to upstream shapes
  (outcome variants, bool/count returns); no in-repo callers outside
  this directory at transcription time.

Reuse (iron rule): SHA-1 engine from ococ lib/project_id.ml, UUIDv7
from Codex_ids, sqlite3-CLI child + hex literals as before; all
surfaces re-transcribed from upstream; no dune dependency on ococ.

Remaining long tail: nested EventMsg payload structs/enums still J.t
in named fields; permissions Windows convention/glob + enforcement
projection + symlink canonicalization depth; items/display full
rendering; error.rs full CodexErr payload taxonomy; compression true
async concurrency; guardian node-repl connector table approximated
by name; PersistentCostBudget number fields as source text;
session_meta/compacted window_id typed fields still flatten Generated
window ids to strings (allocation ordinal recoverable only from raw
JSON, noted in codex_history); retained ord_revision string likewise.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 3 (T2 protocol, 2026-12-23; transcription only, hard rule)

+6,246 insertions / -442 (incl. 2 new files, 5,277 lines); protocol
library 20,758 -> 26,560 lines .ml. `dune build -j 2
occx/lib/protocol` OK incl. selfcheck executable (compile sanity
only; not run, no network, no debugging). STUB markers: 0.

Cleared registered items:
- Nested EventMsg payloads typed (was: J.t in named fields): new
  codex_event_payloads (CodexErrorInfo 30 variants externally tagged,
  misalignment, memory_citation camelCase+note, realtime
  version/voice 35/handoff/item/event 18, model reroute/verification,
  ThreadSettingsSnapshot, SessionNetworkProxyRuntime, ThreadGoal
  camelCase + objective validation, MCP invocation/app-ui/
  CallToolResult/plain_output_text/startup/auth, ext items
  image_gen/clock.sleep/web.search flattened envelope, exec/patch
  enums, request-permissions profile, request-user-input questions,
  dynamic-tool content/response, elicitation 5 modes, guardian
  assessment action 7 variants, review target/output + review_format
  rendering verbatim, hooks enums + HookRunSummary builtin skip,
  AgentStatus/collab refs, plan_tool, raw-response attribution/
  usage-metadata/timing, Duration {secs,nanos}, RequestId untagged,
  RegisteredPath/EnvironmentPathUri supports_owner, base64) and all
  ~60 generated EventMsg record fields rewired to typed codecs.
  Wire corrections found vs upstream: exec output chunk is base64
  bytes (was int64 list); ThreadGoalUpdated/ThreadQueueChanged/
  DynamicToolCallRequest camelCase; request_permissions
  environmentId; request_user_input isBlocking (default true)/
  autoResolutionMs; reply_id/model_context/content_format are
  serde(skip) in-process only; image_generation_end flattened
  fileId|result; Agent/User/SessionConfigured events full upstream
  field sets (moderation/delivery/questions/file_environment;
  image/audio details+order+file_ids+audio_references; approval/
  permission/cwd/network_proxy/rollout_path + legacy sandbox_policy
  projection on decode); PlanUpdate = typed UpdatePlanArgs;
  PrivateSessionEventPayload typed (upstream in-process only,
  externally-tagged convention documented in code).
  Remaining J.t in EventMsg payloads are upstream serde_json::Value
  fields only: TurnModerationMetadata.metadata, McpInvocation/
  DynamicToolCall arguments, CallToolResult content/structured/meta,
  web-search results, elicitation _meta/requested_schema,
  ResponseUsageMetadata.metadata, image_metadata map values,
  dynamic-tool input/output schema.
- items.rs typed: new codex_items -- TurnItem 19 variants (PascalCase
  serde tags; was absent, extra kinds list was snake_case/wrong),
  all item structs + codecs, items/display.rs tree (moderation
  fail-closed StoredModeration decode, wellbeing scores as Number
  source text), UserMessageItem accessors (text_elements byte-range
  offsetting, image/audio order), hook_prompt XML build/parse
  (legacy shape, passthrough metadata), is_safe_plugin_relative_path
  full logic, sandbox_type canonical.
- Display-text pure layer: Items.turn_item_display_text /
  response_item_display_text / content+user_input placeholders,
  Proto.event_msg_display_text (all 88 variants), user_message_
  preview + image/audio order completeness, guardian_command_start.
- rollout/history precision: session_meta.context_window typed
  SessionContextWindow (Generated window ids no longer flattened);
  compacted first/previous/window_id typed ContextWindowId;
  ModelFacingId/ContextWindowId canonical in codex_event_payloads,
  codex_history aliases; next_model_id_ordinals/resumed_window_id
  read allocation ordinal from typed values; latest_disabled_
  plugin_ids reads typed snapshot; approvals environment_cwd typed
  RegisteredPath (canonical in codex_approvals, payloads alias).
- codex_protocol_auxiliary_types approximations corrected to aliases of the
  canonical typed forms: memory_citation, turn_item_kinds,
  is_safe_plugin_relative_path, realtime_handoff_mode (start|steer),
  session_input_reason (chunk|session_end), permission_grant_scope,
  plan_tool step/args, sandbox_type, plain_output_text (per-block
  upstream semantics), review fallback wording. No external callers
  of these names existed. step_status_of_string now returns option
  (canonical signature), was result.
- codex_protocol_selfcheck: user/agent constructions via new
  defaults; pre-existing breakage fixed (turn_context permission_
  profile file_system/network typed constructors, round-2 leftover).

Reuse (iron rule): JSON value shape from ococ lib/json.ml via
Codex_json; base64 pattern from codex_state_db (images.rs STANDARD);
typed sub-codecs reused from Codex_models/Codex_config_types/
Codex_approvals; UUIDv7 from Codex_ids. Everything else carries
codex semantics with no ococ equivalent, re-transcribed from
upstream; no dune dependency on ococ library. Module headers note
sources.

Remaining long tail (not STUB-marked, honest list):
- permissions Windows convention/glob + enforcement projection
  (bwrap/seatbelt plans) + symlink canonicalization depth
  (protocol/src/permissions/*).
- error.rs full CodexErr payload taxonomy (protocol/src/error.rs;
  CodexErrorInfo wire taxonomy now typed, extra codex_error_kind
  wording table remains simplified).
- compression true async concurrency (rollout/src/compression.rs;
  sequential batches of the same outcomes).
- guardian node-repl connector table approximated by name
  (openai_models/guardian.rs).
- PersistentCostBudget number fields as source text
  (protocol/src/budget_units.rs).
- retained ord_revision / source_revision still string, upstream
  ResponseItemId (history/src/retained_source.rs); typed move needs
  response_item_id relocated before the ordered type in
  codex_history (mechanical, ~10 sites).
- Op payloads still raw J.t for realtime/recover/thread-settings/
  elicitation/dynamic-tool/review/guardian ops (protocol.rs Op is
  in-process, not serde; typed forms exist in payloads/items for
  most payloads, rewiring is integrator-visible).
- EnvironmentPathUri full parse/validation + RegisteredPath
  resolve_uri/path-convention depth (utils/path-uri); only
  supports_owner/supports_remote_owner transcribed.
- request_user_input_question in codex_protocol_auxiliary_types remains the
  simplified legacy record (options as label/description pairs);
  canonical typed form is Codex_event_payloads.
  request_user_input_question. No in-repo callers of the extra one.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST). Integrator follow-ups: occx/lib/
codex_session.ml two constructions (User/Agent_message_event) need
the new fields or { Proto.user_message_event_default with ... } /
{ Proto.agent_message_event_default with ... }; CONTRACT.md section
1 wording can drop "nested payload structs ride as named JSON
fields" (now typed; Raw_event only unknown tags, Value fields
opaque by upstream design).

## Round 4 (T2 protocol long tail, 2026-12-23; transcription only, hard rule)

Protocol library 26,560 -> 30,352 lines .ml (incl. new
codex_path_uri.ml). `dune build -j 2 occx/lib/protocol` OK incl.
selfcheck executable (compile sanity only; not run, no network, no
debugging). STUB markers: 0.

Cleared registered long-tail items:
- Op payloads fully typed (was raw J.t): ConversationStartParams +
  transport (websocket/webrtc/existing-call), RealtimeAttachment
  Options/ExistingCallAuth, RealtimeSidebandTransport, Conversation
  Audio/Text/SpeechParams + text role/output modality, RecoverTurn
  (ThreadSettingsOverrides + TurnStartOptions), SuspendTurnAnd
  Shutdown, ThreadSettings, ReplaceDynamicTools (DynamicToolSpec
  list), TurnSettingsUpdate/Outcome, InterAgentCommunication,
  ResolveElicitation (RequestId + ElicitationAction; content/meta
  stay Value per upstream), DynamicToolResponse/Result, Review
  (ReviewRequest), ApproveGuardianDeniedAction
  (GuardianAssessmentEvent), SetThreadMemoryMode (typed enum).
  Reply channels as callback shapes (oneshot T->bool, watch
  unit->bool, mpsc unit->string option / string->bool);
  CodexResult = (T,string) result. Supporting types transcribed:
  RequestCountry, WindowsSandboxLevel, ShellEnvironmentPolicy +
  WildMatch pattern, HookEventsToml/MatcherGroup/HookHandlerConfig,
  ProfileWorkspaceRoot/PermissionProfileSnapshot,
  EnvironmentConfig(State)/PluginsConfig, TurnEnvironment
  Request(s)/Selection(s) + select/select_all/has_same_workspace/
  into_request(s)/has_full_access, AdditionalContextEntry validate
  (wording verbatim), W3cTraceContext, TurnStartOptions +
  CyberFallback request/progress, TurnInputSubmission/
  NotSubmittedReason, SuspendTurnOutcome, PromptCacheTtl,
  RecoverTurnRequest. Owner-managed exec/mcp/network policy fields
  are named wire records (config/network crates own their typing).
- EnvironmentPathUri full parse/validation + RegisteredPath
  resolve_uri/path-convention: new codex_path_uri (utils/path-uri
  lib/environment_path_uri/registered_path/windows/
  absolute_path_normalization/platform + api_path_string
  LegacyAppPathString + model-facing-id environment alias).
  PathUri typed record (host + encoded path): parse (file scheme,
  credentials/port/query/fragment errors verbatim, dot-segment
  resolution, drive-letter uppercase, localhost removal, drive-pipe
  escape), infer_path_convention, opaque fallback (bad-path base64),
  basename/parent/ancestors/starts_with/overlaps/lexical_depth/
  relative_path_from/relative_path_to, join/join_descendant,
  from_abs_path/from_absolute_native_path (POSIX + Windows drive/
  UNC/device-namespace normalization), to_abs_path, into_file_link,
  parse_link_path rewrite detection, check_file_link_target
  (Windows device/UNC/IPC table), for_file_link, eq/hash windows
  identity. EnvironmentPathUri new/parse/display, parse_environment
  _path (registered vs envNNN alias, UTF-8 model path rule),
  supports_owner/remote_owner, RegisteredPath::resolve_uri.
  LegacyAppPathString from_path_uri(_exact)/to_path_uri/
  resolve_against (home-relative, mismatched-convention wording)/
  with_file_reference/render_for_ui + error taxonomy verbatim.
  Wired: approvals RegisteredPath.rp_path : PathUri (codec strict),
  payloads path_uri/environment_path_uri typed (image pathUri/
  savedPathUri codecs validate), guardian write_stdin cwd, items
  command-execution cwd + image-view path. Deviation noted in
  module header: url-crate IDNA/IPv4 host rewriting not reproduced
  (host lowercased verbatim).
- Retained ord_revision/source_revision typed ResponseItemId:
  response_item_id canonical moved to Codex_event_payloads (history
  aliases), Ordered.ord_revision : response_item_id option,
  RetainedSource.source_revision typed, checkpoint revision wire =
  untagged ResponseItemId JSON, next_revision minters typed.
- PersistentCostBudget number fidelity: Codex_json.json_number
  typed wrapper (grammar-validated, source spelling preserved,
  as_i64/as_f64/is_i64/is_u64/is_f64, from_f64 None on NaN/inf);
  the four cost fields are json_number (was bare string).
  BudgetUnitsSum corrected to compensated f64 checked_add verbatim
  (was int64 placeholder) in codex_protocol_auxiliary_types.
- request_user_input_question canonical typed form in
  codex_protocol_auxiliary_types is now an alias of Codex_event_payloads
  (is_other/is_secret/options typed; was label/description pairs).
  Also ItemRetention/CyberFallback/PromptCacheTtl corrected there
  and aliased to protocol_types canonical forms; RequestCountry and
  ShellEnvironmentPolicy likewise aliased.
- zstd codec semantics: compress now matches encode_zstd_to_writer
  frame shape (level 3, pledged src size via --stream-size so
  Frame_Content_Size is present, --no-check since upstream checksum
  flag defaults off and CLI defaults on); frame header parser
  (magic/skippable/FCS flag/single-segment/window descriptor/
  dictID/checksum, get_frame_content_size), seekable_reader byte
  semantics (read_rollout_prefix None for nonregular, cancellable
  snapshot reader 64KiB chunks, "rollout read cancelled",
  rollout_contains_prefix_bytes first-frame lower bound),
  read_metrics failure classification table verbatim +
  error_metrics error_kind labels, read_diagnostics failure details
  + one-report-per-minute gate.
- SQLite projection/schema/migration/fold: connection.rs
  JournalModePolicy (InitializeWal/InitializeDelete/RequireDelete
  with "NFS database requires DELETE journaling, found {journal}"
  wording), empty-DB-only journal/auto_vacuum adoption (INCREMENTAL
  runtime / FULL private images), synchronous EXTRA for DELETE /
  NORMAL for WAL matched per connection, rollback busy 60s /
  acquire 120s / pool sizes, busy_retry (SQLITE_BUSY family,
  100/200ms, two extra attempts) wired into exec_sql, per-path
  journal cache replacing unconditional WAL forcing, RuntimeDbSpec
  table (7 DBs, phases, background_reclamation, recovery mode),
  validation quick_check_once (once per file identity, attempts
  recorded before validation). Projection fold: builder agent_path
  falls back to source.get_agent_path() (thread_spawn), and
  SessionSource wire tag fixed to "subagent" (serde lowercase;
  decode still accepts legacy "sub_agent") so the source column and
  guardian detection agree with upstream bytes.
- Redact pattern table (protocol/history-adjacent): shell
  _environment default excludes *KEY*/*SECRET*/*TOKEN*
  case-insensitive WildMatch, NON_INHERITABLE_ENV_VARS scrub,
  set_tool_call_id_env_var, populate_env steps 1-6 (inherit
  all/none/core UNIX table, default+custom excludes, set,
  include_only, thread id, non-inheritable final scrub),
  RedactedString ("<redacted>" debug) + SerdeRedactedString
  ("[redacted]" serialize) from utils/redacted-string.

Reuse (iron rule): engine patterns only from ococ (sqlite3/zstd CLI
child, hex-literal SQL, JSON source-text numbers, SHA-384); percent/
base64 patterns from round-3 payloads; every codex-semantics surface
re-transcribed; no dune dependency on ococ library. New-module
headers note why ococ code could not be reused directly.

Remaining long tail (not STUB-marked, honest list):
- permissions Windows convention/glob + enforcement projection
  (bwrap/seatbelt plans) + symlink canonicalization depth
  (protocol/src/permissions/*).
- error.rs full CodexErr payload taxonomy (protocol/src/error.rs;
  CodexErrorInfo wire taxonomy typed, extra wording table simplified;
  Op CodexResult carries wording as string until then).
- compression true async concurrency (rollout/src/compression.rs;
  sequential batches of the same outcomes); zstd block-level decode
  stays with the system CLI child (frame header parsed in-process).
- guardian node-repl connector table approximated by name
  (openai_models/guardian.rs).
- EnvironmentConfig exec/mcp/network policy payloads are named
  wire records; full typing belongs to config/network-policy crates
  (RequirementsExecPolicy, EnvironmentMcpPolicy,
  EnvironmentNetworkPolicy).
- PathUri url-crate IDNA/IPv4 host rewriting not reproduced;
  config_path.rs (utils/path-uri) not transcribed.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST). Integrator follow-ups: Op constructors
outside this directory must supply typed payloads + reply callbacks
(no in-repo callers at transcription time); RegisteredPath.rp_path
and EnvironmentPathUri are records now (construct via
Codex_path_uri.path_uri_parse/from_abs_path /
environment_path_uri_new/of_string, render via *_to_string);
PersistentCostBudget cost fields are Codex_json.json_number;
retained next_revision minters must return response_item_id;
read_rollout_prefix returns string option option (None =
nonregular/missing representation upstream Option).

## Round 5 (T2 protocol long tail, 2026-12-23; transcription only, hard rule)

Protocol library 30,352 -> 34,064+ lines .ml (incl. new
codex_protocol_error_state_decisions.ml, 3,300+ lines). `dune build -j 2
occx/lib/protocol` OK incl. selfcheck executable (compile sanity
only; not run, no network, no debugging). STUB markers: 0.

Task areas cleared:
- error classification full table: protocol/src/error.rs +
  agent_error.rs typed end to end - CodexErrorDetails all 54
  variants with Display wording verbatim, CodexErr wrapper
  (subreason snake_case, RetryAfter deadline, agent context
  first-wins), CodexErrKind analytics names incl. published
  landlock rename, retry policy table (Never/ServerDirected/
  Backoff/FallBackToHttp incl. runtime-auth-denial guard),
  retry_delay with async-utils backoff (200ms doubling, jitter
  injected) and Retry-After header parsing (delay seconds +
  IMF-fixdate), to_codex_protocol_error, http_status_code_value,
  to_error_event, UnexpectedResponseError display/body extraction
  (1000-byte ellipsis truncation), UsageLimitReachedError full
  plan/workspace/promo copy with local retry timestamp + day
  suffix, EnvVarError, SandboxErr, get_error_message_ui with
  truncate_middle_chars (2KiB, marker outside budget), auth
  PlanType untagged Known/Unknown with hc/education aliases.
- serde compatibility edges: strict derive semantics as helpers
  (deny_unknown_fields first-unknown wording, duplicate field,
  missing field, Option missing-vs-null-vs-wrong-type, default
  null rejection, integer range/float-spelling rejection,
  unknown-variant wording, serde(other), untagged order with
  generic error, internally/externally tagged incl. unit-payload
  and multi-key rejection, flatten last-wins BTreeMap order,
  alias duplicate detection, skip_serializing_if predicates) +
  concrete deny_unknown decoders (plan_tool, request_permissions,
  environment plugin config, AsyncUserInputQuestion, mcp_policy
  matchers). Wire fixes in existing codecs: CodexErrorInfo
  unknown future tag/payload -> Other while known payloads stay
  strict (u16 status, unit-variant payload rejection,
  {"other":...} rejection, bare struct-variant tag rejection);
  WebSearchAction missing type is an error, not Other.
- redact precision: secrets/src/sanitizer.rs redact_secrets +
  redact_command_history as hand scanners in upstream order
  (bearer/AWS/OpenAI key/secret assignment; whole-command
  triggers, URL userinfo, sk-/github_pat_/gh[pousr]_ with
  escape-or-boundary prefix, assignment masked through end of
  line), Unicode word boundary and (?i) Kelvin/long-s folding,
  Unicode whitespace classes.
- PathUri edges: utils/path-uri config_path.rs
  (resolve_config_path(_uri), to_config_path_string,
  validate_config_path(_text), validate_glob_directory - glob
  metacharacters, Windows component colons, mixed home
  separators, bare drive, NUL) + native_path_bytes.rs
  (join_native_bytes non-UTF8 POSIX preservation,
  join_native_no_dotdot parent-component rejection) + WHATWG
  host rewriting (percent-decode, forbidden codepoints, IPv4
  decimal/octal/hex with overflow and last-part limits, IPv6
  canonical zero compression, domain punycode labels) wired as
  path_uri_parse_strict over the base parser.
- zstd codec semantics: frame/block/dictionary structure
  validation (reserved descriptor bit now rejected in
  Codex_rollout_filesystem, reserved block type, Block_Maximum_Size
  min(window,128KiB), pledged-size mismatch, checksum length,
  skippable frames, concatenated streams, dictionary-ID
  requirement/mismatch, dictionary header magic), streaming
  feed/finish boundary state, encoder header byte contract
  (level 3, windowLog 21, pledged FCS, no checksum/dictionary),
  skippable frame construction. Block entropy decoding stays
  with the system zstd CLI child.
- rollout compression/recovery edges: plain/compressed path
  semantics verbatim (any .zst strip, rollout.jsonl.zst fallback,
  parse_rollout_file_name), existing path regular-file-only
  plain-before-compressed, Rust Lines semantics (empty lines
  kept, CR stripped, invalid UTF-8 error), bounded reader is
  decoded BYTES with FileTooLarge wording and custom-attachment
  no-sibling-switch, NotFound representation-transition retries
  (4 opens, 50ms), compress already-compressed skip + changed
  recheck (len/mtime/perm/ctime) + access-metadata copy
  (chown/chmod/mtime) + sync + noclobber hard-link publish,
  materialize 0600 temp + metadata + sync + noclobber +
  remove-source NotFound tolerance, worker outcome tags/ratio
  basis points/stale-temp and run-marker decisions/stage tables.
- SQLite backend semantics: SqliteConfig record (home/logs
  home/enforcement, equality scope, with_state_home_from,
  validate_log_dir sidecar conflicts, legacy logs path,
  reclamation paths), journal policy selection, pool options
  (read-write/read-only/in-memory/legacy-cleanup), after_connect
  and initialize pragma scripts, busy retry loop, migration
  plan (dirty-first, checksum, ignore_missing, 38->39 renumber)
  and run_migrations rewritten as ONE BEGIN IMMEDIATE script
  (renumber + pending + rows, .bail on so failure rolls back
  whole; dirty refused before any side effect), quick_check
  classification (corruption vs incomplete) + budget/progress
  constants, private DB checks (0700 dir, 0600 files, nlink,
  sidecars, noclobber create) + export/NFS policy wording, NFS
  header WAL detection (bytes 18/19), migration lock constants,
  prepare paths + failure wording, group_access_preserved,
  RuntimeDbInitError wording, open decision (backup-and-rebuild
  vs keep vs close-and-fail), is_nfs longest-mount resolution
  with octal unescaping (precedence bug fixed),
  sqlite_error_detail_is_lock verbatim, extended-code corruption/
  busy classification, backup layout verbatim
  (db-backups/sqlite-<secs>-<seq>/, blocking-home move, missing
  files error). Guardian node-repl connector table exact
  (mcp.rs is_node_repl_backed_*) replacing the name approximation.

Reuse (iron rule): engine patterns only from ococ (sqlite3/zstd
CLI child, hex-literal SQL, JSON source-text numbers, SHA-384);
every codex-semantics surface re-transcribed from upstream; no
dune dependency on ococ library. New module header notes why.

Remaining long tail (not STUB-marked, honest list):
- permissions Windows convention/glob + enforcement projection
  (bwrap/seatbelt plans) + symlink canonicalization depth.
- compression true async concurrency (sequential batches of the
  same outcomes); zstd block entropy decode via CLI child;
  dictionary entropy-table (FSE/Huffman) parsing not transcribed.
- IDNA UTS46 mapping/validity tables beyond case fold + punycode;
  Retry-After RFC 850/asctime date forms (IMF-fixdate only).
- redact Unicode word-char table is range-approximated outside
  the tested boundary cases; URL scheme \w is ASCII-scoped.
- SQLite execution_time in _sqlx_migrations stays 0 (sqlx writes
  elapsed ns); quick_check progress-handler budget is a constant
  table, the CLI child cannot interrupt mid-check; macOS ACL and
  Windows private-directory guards are predicate-only on Linux.
- Op CodexResult still carries wording as string in
  codex_protocol_types; the typed CodexErr now exists in
  codex_protocol_error_state_decisions for the integrator to rewire.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST). Integrator follow-ups:
read_bounded_rollout_lines second argument is now max BYTES
(was max lines; no in-repo callers); backup_runtime_db_for_
fresh_start returns (runtime_db_backup list, string) result
(no in-repo callers); split_lines now keeps empty lines and
returns [] on invalid UTF-8 (split_lines_result carries the
error); compress_rollout_file on an existing .zst returns it
unchanged instead of overwriting.

## Round 6 (T2 protocol, 2026-12-23; transcription only, hard rule)

Protocol library 34,200 -> 37,931 lines .ml (+3,731: new
codex_zstd_entropy.ml 1,967 + codex_rollout_typed_payloads.ml 1,764; dune
module list +2). `dune build -j 2 occx/lib/protocol` OK incl.
selfcheck executable (compile sanity only; not run, no network,
no debugging). STUB markers in new modules: 0. Only
occx/lib/protocol/ touched; no commit/push.

Task areas cleared:
- [x] rollout/src/compression.rs + compression/{read_diagnostics,
  read_metrics,blocking_reader}.rs + seekable_reader.rs (zstd
  crate 0.13 / RFC 8878 entropy layer) -> codex_zstd_entropy:
  forward/reverse bitstreams (sentinel), FSE normalized-count
  header parse/write (accuracy log 4-bit stored-5, threshold
  variable-length counts, zero repeat flags, remaining=1 stop,
  per-table accuracy-log caps LL/ML 9, OF 8, Huffman weights 6),
  FSE decode-table build (low-probability tail, step spread,
  rank/nbBits/base), FSE state init/peek/decode/update, FSE
  sequence encode as decode-table inverse (last symbol by peek,
  no transition bits), frequency normalization to a valid
  distribution (low-probability -1 cells, largest remainder;
  encoder choice, not libzstd rounding), Huffman weights
  (direct nibbles and FSE-compressed two-state interleaved,
  implied last weight via weight_total/table_log recovery,
  Kraft power-of-two check), Huffman code assignment by
  increasing weight/symbol order over consecutive decode slots,
  length-limited weights from frequencies (package-merge),
  1X1 and 4X1 stream decode/encode (jump table, segment
  rounding), literals section header (raw/RLE/compressed/
  treeless, all size formats) + literals decode carrying the
  Huffman table forward, sequences section header (count forms,
  modes byte reserved-bit rejection) + table resolution in
  LL/OF/ML order (RLE/FSE/repeat; LL predefined distribution
  accuracy log 6 transcribed), literal-length code base/extra
  table 0..35 and inverse, offset value/repeat-offset semantics
  (values 1..3 by literal-length-zero table, rotation, initial
  1/4/8), sequence execution against dictionary prefix with
  overlapping match copy and offset bound, dictionary format
  (magic 0xEC30A437, ID, entropy tables in Huffman/offset/
  match-length/literal-length order, three LE32 repeat offsets
  bounded by content, raw-content dictionary, frame dictionary
  ID satisfaction), frame/block precision (window descriptor
  exponent/mantissa, window log 10..31, block maximum
  min(window,128KiB), FCS field widths and 2-byte +256 bias,
  dictionary-ID field widths, skippable magic range), XXH64
  full implementation + frame checksum low-32 verify with
  libzstd error wording.
- [x] history/src/rollout_payload.rs + lib.rs
  (CodexHarnessMetadata, ResponseItemEnvelope, GuardianMcpHandoff,
  RealtimeHandoff/SessionInputMetadata, ImageReplaySource) +
  retained_context.rs/retained_source.rs/sender_user_messages.rs/
  guardian_history.rs (strict forms) -> codex_rollout_typed_payloads:
  strict serde helpers (missing/duplicate field, invalid type,
  u64/i64/f64/u8 ranges, BTreeMap sorted last-wins, BTreeSet
  sorted dedup), CodexHarnessMetadata all 30 wire fields in
  declaration order with skip rules (serde(skip) fields ignored,
  client_authored always serializes, fallback_token_limit_override
  rename), confirmed_delivery/mark_retained_sources_incomplete,
  RetainedContext checkpoint strict defaults (verified_answers +
  incomplete required, user_messages_incomplete default true,
  Ordered flattening, message_retention flattened policy),
  RetainedContextEvent strict variants, CompactedItem assembled
  typed (ItemPayload id_allocation strip/reattach only beside an
  id, replacement-history metadata parallel-list presence and
  length errors verbatim, guardian-history typed envelopes,
  retained context, MCP origins, legacy numeric window_id ->
  window_number get-or-insert, compaction_response_id /
  latest_token_usage_record always serialize), RolloutItemWire
  strict encode/decode all 13 classes (unknown-variant wording
  with variant list, payload required, metadata only on
  response_item, delivered-assistant-message rewrite both
  directions, rejected-audio injection only into failed
  TurnComplete with "audio rejection requires a failed turn",
  extraction only for TurnComplete, turn_context compatibility
  sandbox_policy/file_system_sandbox_policy appending).
- [x] protocol/src/security_risk.rs (scores BTreeMap, call_id,
  opaque action Value, sampled_at RFC3339 validation),
  protocol/src/realtime.rs strict RealtimeItem (required fields,
  flattened content variants, enum spellings), protocol/src/mcp.rs
  McpResourceOriginCheckpoint + McpResourceOrigin typed.

Reuse (iron rule): ococ has no zstd/FSE/Huffman code (bulk decode
stays with the system zstd CLI child in Codex_rollout_filesystem, the
ococ sqlite_store engine pattern); typed payloads reuse
Codex_history/Codex_event_payloads/Codex_models shapes unchanged
(retained source, sender messages, guardian omissions, resume
metadata, realtime content, response items). No dune dependency
on the ococ library; module headers note upstream paths and why.

Remaining long tail (honest list):
- Predefined match-length and offset FSE distributions and the
  match-length code base/extra-bits table are NOT transcribed
  (not derivable from the codex tree; the zstd crate delegates to
  libzstd). Mode_predefined for ML/OF therefore errors explicitly
  in sequences_parse_tables; LL predefined is transcribed.
  Sequence FSE bitstream initial-state/extra-bit reading order
  and full compressed-block decode wiring remain with the CLI
  child; sequence execution takes decoded triples.
- FSE-compressed Huffman weight stream termination follows the
  pair-decode loop; a tail of zero-bit FSE transitions after the
  last nonzero bit is not distinguished. Dictionary training
  (COVER) is libzstd surface codex never calls; not transcribed.
  FSE/Huffman encoder output is spec-valid, not byte-identical
  to libzstd's encoder choices.
- Rollout envelope layer (Codex_rollout) still preserves
  security_risk/retained/realtime/compacted subfields raw for
  unknown-future tolerance; codex_rollout_typed_payloads is the strict
  layer integrators call. Resume metadata decode still goes
  through the lenient Codex_history codec. Inter-agent
  id_allocation is parsed and dropped when the communication id
  is absent, but not reattached to the string id representation.
- Prior long tail unchanged: permissions Windows/glob +
  enforcement projection, compression true async concurrency,
  IDNA UTS46 tables, Retry-After RFC850/asctime, redact Unicode
  word table, SQLite execution_time/quick-check interrupt,
  Op CodexResult string wording.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 7 (T2 protocol, 2026-12-23; transcription only, hard rule)

Protocol library 37,931 -> 40,588 lines .ml (+2,657: new
codex_archive_codec.ml 2,624 + zstd predefined distributions net
+33; dune module list +1). `dune build -j 2 occx/lib/protocol` OK
incl. selfcheck executable (compile sanity only; not run, no
network, no debugging). STUB markers in new module: 0. Only
occx/lib/protocol/ touched; no commit/push.

Task areas cleared:
- [x] tar/gzip codec semantics for the upstream archive call
  sites (feedback/src/rollout_archive.rs + archive.rs BudgetWriter
  + upload.rs envelope gzip, plugin-materialization/src/
  plugin_bundle_archive.rs pack/unpack; workspace pins tar =0.4.45
  default-features=false, flate2 1.1.8) -> codex_archive_codec:
  DEFLATE decode (stored/fixed/dynamic blocks, canonical Huffman
  with zlib oversubscribed/incomplete rules incl. single-code and
  empty-distance acceptance, code-length RLE 16/17/18, length/
  distance base+extra tables, invalid block type / stored NLEN /
  repeat / distance-too-far / symbol 286-287 / distance 30-31
  classification, output budget, preset window) and encode
  (flate2 level mapping none/fast/default/best = 0/1/6/9, zlib
  level config good/lazy/nice/chain, hash-chain LZ77 with lazy
  evaluation, package-merge length-limited Huffman, code-length
  RLE, stored/fixed/dynamic chosen by exact bit cost); gzip
  member header parse (FTEXT/FEXTRA/FNAME/FCOMMENT/FHCRC,
  reserved-flag and method rejection, header CRC16) and encode
  (flate2 default header mtime 0 / OS 255 / XFL by level),
  CRC32/ISIZE trailer verification, single-member GzDecoder vs
  MultiGzDecoder concatenation vs trailing-data rejection,
  encode-if-smaller envelope rule + magic sniff; zlib wrapper
  (FCHECK, CINFO, FDICT/Adler-32 dictionary check, trailer);
  tar header layout ustar/GNU/V7 (all fields, magic/version,
  prefix split, GNU atime/ctime/sparse[4]/isextended/realsize),
  octal and GNU base-256 numeric fields both directions,
  checksum write (6 digits NUL space) and unsigned+signed verify,
  entry-type table and tar-crate is_file/is_dir/is_symlink/
  is_hard_link predicates, Header::new_gnu/new_ustar defaults,
  Builder append_data/append_dir/finish (GNU 'L'/'K' longname/
  longlink "././@LongLink" entries, ustar prefix split errors,
  two-zero-block finish, no 20-block record padding), reader
  folding longname/longlink and pax 'x'/'g' (record length
  grammar, path/linkpath/size overrides, unknown keys kept),
  sparse expansion (oldgnu map + extended sparse header blocks,
  pax GNU.sparse.major=1 text map and real_size), truncated/
  bad-checksum classification; upstream semantics as pure
  functions (BudgetWriter FileTooLarge-before-write,
  SizeLimitedBuffer ArchiveTooLarge wording, append_rollout
  filename sanitisation + custom-rollout-<index>.jsonl renaming +
  mode 0o600/mtime 0/GNU Regular header, rollouts.tar.gz at
  Compression::default behind the budget with the
  "compressed rollout archive exceeds the size limit" message,
  envelope framing byte arithmetic, checked_tar_output_path
  escape/empty/Windows-colon rejection, plugin unpack plan
  dir/file/link/unsupported classification with total extracted
  budget and verbatim PluginBundleUnpackError wording, tar.gz
  pack/unpack helpers).
- [x] zstd ML/OF predefined FSE distributions (round-6 long
  tail): match-length accuracy log 6 counts for codes 0..52
  (1,4,3,2x6,1x37,-1x7) and offset accuracy log 5 counts for
  codes 0..11 (1x6,6,4x5) transcribed beside the literal-length
  table in codex_zstd_entropy; sequences_parse_tables now
  resolves Mode_predefined for all three symbol kinds in
  LL/OF/ML order consuming no block bytes (was: LL only, ML/OF
  explicit err_parameter).

Reuse (iron rule): ococ has no tar reader/writer and no inflate;
its only gzip code is the stored-block stream in
lib/http_server.ml, whose CRC32 table/update (0xedb88320
reflected) and Adler-32 loop are carried into codex_archive_codec
in the same shape. Everything with codex semantics (entry
classification, filename rules, budgets, error wording) is
re-transcribed from the upstream call sites; no dune dependency
on the ococ library. Module header notes upstream paths.

Remaining long tail (honest list):
- Encoder byte-identity vs miniz_oxide/libzstd is not claimed:
  LZ77 search, block splitting (single compressed block per
  deflate_encode call; no streaming flush API beyond the stored
  sync-flush shape ococ already had), and Huffman length limiting
  produce spec-valid streams at the same level mapping.
- tar: xattrs/ACL entry types ('A'/'a' Solaris, SCHILY.xattr pax
  keys) are parsed as other/pax records but not applied on
  unpack; hard-link/symlink creation, mode/mtime/ownership
  application, and filesystem unpack itself stay with the
  caller's extraction layer (plan only, matching
  plugin_bundle_archive's checked-path + classification split);
  pax GNU.sparse 0.0/0.1 offset/numbytes key-pair maps are not
  folded (major=1 and oldgnu maps are); append_path filesystem
  metadata collection (uid/gid/uname from stat) is caller-side.
- gzip: FHCRC is verified on decode but not emitted on encode
  (flate2's GzEncoder never emits it); FEXTRA subfield parsing
  beyond the raw bytes is left to callers.
- zstd: sequence FSE bitstream initial-state/extra-bit reading
  order and full compressed-block decode wiring remain with the
  CLI child (unchanged from round 6); match-length code
  base/extra-bits table still not transcribed (sequence execution
  takes decoded triples).
- Prior long tail unchanged: permissions Windows/glob +
  enforcement projection, compression true async concurrency,
  IDNA UTS46 tables, Retry-After RFC850/asctime, redact Unicode
  word table, SQLite execution_time/quick-check interrupt,
  Op CodexResult string wording.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 8 (T2 protocol): generated TS/Python schema + SDK type semantics

New modules (30,823 lines total), dune build occx/lib/protocol
-j2 OK (compile sanity only; hard rule until 2026-12-24 07:36
CST, no network/login/dialogue testing, no debugging). Only
occx/lib/protocol/ touched; no commit/push.

- [x] codex-rs/app-server-protocol/schema/typescript/*.ts
  (95 root/v1 types) + index.ts barrel (95 re-exports + `export
  * as v2`) -> codex_generated_schema (20,670 lines with v2)
- [x] codex-rs/app-server-protocol/schema/typescript/v2/*.ts
  (753 types) + v2/index.ts (753 re-exports)
  -> codex_generated_schema
- [x] codex-rs/app-server-protocol/schema/typescript/
  serde_json/JsonValue.ts -> json_value (null = JsonValue_Null
  constructor at top level)
- [x] 849 TS types total as OCaml types in one mutual group
  (+1,142 anonymous branch/field types): 561 records, 147
  literal unions (closed variants + _to_wire/_of_wire), 84
  mixed/tagged unions (53 with _tag discriminant extractors),
  170 intersections (field merge / flatten referenced record /
  distribute over union; 3 record+index-signature extra_entries),
  52 index-signature maps + 34 Record<K,V> maps as association
  lists, Record<string,never> empty types, tuples, bigint =
  int64, unknown/any = Codex_json.t, number refined via Python
  schema (107 int64 + 173 int64 by field name + 1 float, 11 stay
  ts_number). `field?: T` = T optional (Absent/Present) kept
  distinct from `T | null` = T option, composing where upstream
  composes. 5 root/v2 name duplicates: root copies v1_<name>
  (SessionSource/WebSearchAction genuinely differ root vs v2).
  Mapping tables: type_mappings (849), field_mappings (2,738:
  ts_field/python_field/ocaml_field/optional/nullable/ts_type/
  python_type/python_default), variant_mappings (1,757).
  Naming rules transcribed as code: camel_to_snake
  (update_sdk_artifacts.py _camel_to_snake regex semantics),
  pascal_of_literal (_to_pascal_case), discriminator_keys
  (type/method/mode/state/status/role/reason),
  _variant_definition_name branch-naming rule in module header.
- [x] sdk/python/src/openai_codex/generated/v2_all.py (1,221
  classes: 983 BaseModel, 142 Enum, 5 open (str,Enum), 91
  RootModel, 1 legacy alias) -> codex_generated_python
  (7,979 lines): 749 name-shared classes point at
  Codex_generated_schema, 472 Python-only synthetic branch
  classes transcribed as OCaml types (+429 anonymous literal
  types, 1,558 field rows). populate_by_name / extra forbid
  (21) / extra allow (2) / Field(alias,title) / defaults /
  open-enum _missing_ (5, _Unknown constructor where
  Python-only) / model_validator recorded in class_mappings
  (1,221 rows). Python `T | None = None` absent-vs-null
  collapse recorded, not reproduced.
- [x] sdk/python/src/openai_codex/generated/
  notification_registry.py: KnownNotificationPayload (86),
  NOTIFICATION_MODELS (88 methods), direct (28) vs nested (2)
  turn-id carrier tables -> codex_generated_python tables +
  sdk_py_known_notification_payload variant in codex_sdk_types.
- [x] sdk/python/scripts/update_sdk_artifacts.py generation
  rules (datamodel-codegen flags, variant naming, open-enum
  post-passes, legacy alias) -> module headers + naming code.
- [x] sdk/typescript/src/*.ts hand-written types (59 aliases:
  codexOptions 3, events 11, items 22, thread 6, threadOptions
  5, turnOptions 2, functionTools 2, internal appServer 3 /
  appServerEvents 2 / appServerOptions 1 / appServerResume 1 /
  cli 1) + index.ts (39 re-exports) + 6 classes as opaque
  handles -> codex_sdk_types (2,174 lines with Python side).
  Omit field subtraction, Extract discriminant branch, typeof/
  keyof const-object values, AbortSignal/AsyncGenerator/
  Promise host types transcribed.
- [x] sdk/python/src/openai_codex/*.py hand-written types
  (51 classes + 15 aliases: _inputs/_run/_output/models/
  _approval_mode/_sandbox/errors/_goal/_login/_message_router/
  client.CodexConfig/_runtime_requirements/api handles) +
  __init__ exports (39) + types.py exports (37)
  -> codex_sdk_types; errors hierarchy as sdk_py_error variant
  + map_jsonrpc_error code table.

Reuse (iron rule): Codex_json.t (ococ lib/json.ml value shape,
carried in round 1) for unknown/any/Any; identifier rules from
ococ lib/codemode_schema.ml; shared TS/Python types transcribed
once (S/P module references, no duplication). Checked ococ
lib/codemode_schema.ml, lib/schema_contracts.ml, lib/aisdk_*.ml:
opencode code-mode/schema/AI-SDK semantics, no codex app-server
schema or SDK type layer to reuse, so the transcription is new;
no dune dependency on the ococ library. Module headers note
upstream paths per type group; per-type paths in type_mappings.

Remaining long tail (honest list):
- schema/json{,/v1,/v2}/*.json (335 JSON Schema documents) and
  schema/precomputed/*.json.zst not transcribed as separate
  artifacts: they are the generator input for the same type set
  transcribed from the TS/Python output; JSON Schema constraint
  keywords (pattern/format/min/max, descriptions) are not
  carried into the OCaml types.
- No JSON codecs generated for the 849+472 types (types +
  mapping tables + wire/tag functions only); pydantic/ts-rs
  validation behaviour (model_validator display fallback,
  _missing_ minting, populate_by_name acceptance) recorded in
  tables, not executed.
- 11 TS number fields stay ts_number (float) where the Python
  schema gives no int/float refinement; Python int is int64
  (arbitrary precision not modelled).
- SDK behaviour classes are opaque handles (method surfaces
  belong to appserver/cli tracks); sdk/typescript samples/ and
  tests/, sdk/python examples/, notebooks/, docs/, tests/ and
  sdk/python-runtime type shapes not transcribed.
- Host synchronisation fields (threading.Condition,
  queue.Queue, LockType) opaque Codex_json.t.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 9 (T2 protocol): JSON Schema 335 docs + precomputed + codec generator

New modules codex_json_schema (4,154 lines) + codex_json_schema_validator_codecs
(1,463 lines), dune module list +2. `dune build -j 2 occx/lib/protocol`
OK incl. selfcheck executable (compile sanity only; hard rule until
2026-12-24 07:36 CST, no network/login/dialogue testing, no debugging;
build-dir was a protocol-local temp dir, removed after, because /tmp
tmpfs was full with other tracks' build dirs). Only
occx/lib/protocol/ touched; no commit/push.

- [x] codex-rs/app-server-protocol/schema/json/*.json (37: 35 root
  type docs + 2 aggregate bundles) + json/v1 (2) + json/v2 (296) =
  335 documents embedded verbatim (minified, key order/keywords/
  titles/descriptions byte-identical) in codex_json_schema with
  per-document registry (scope/title/$schema/root type/description/
  definitions/root required+properties/additionalProperties shape/
  distinct $ref targets/schema-position keyword census/raw bytes).
  Census (333 type docs): type 14869, title 3853, properties 3581,
  description 3546, required 3309 (7019 entries), $ref 3061 (647
  distinct, all internal #/definitions/<Name>), enum 2731 (4895
  values), anyOf 1259, items 884, default 781, format 757, oneOf
  475, minimum 345, additionalProperties 339 (221 false/84 schema/
  34 true), $schema 333 draft-07, allOf 229, definitions in 186
  docs (2424), minLength 27, uniqueItems 2, const 1, min/maxItems
  1 each. Absent: pattern, maximum, exclusive bounds, maxLength,
  multipleOf, patternProperties, not/if/then. Formats are schemars
  numeric only (int64 354, uint32 99, uint16 84, uint 63, uint8 57,
  uint64 42, int32 39, double 19). Aggregates: root bundle 85
  entries = 84 definitions + definitions.v2 namespace map (748 v2
  definitions, not a schema node); v2 bundle 758 definitions.
  $ref graph as generated edge table (3,578 doc->target edges over
  all 335 docs) + reachability/reverse-lookup/description-index
  queries in codex_json_schema_validator_codecs.
- [x] Draft-07 validator executing the used keyword set ($ref
  resolution incl. definitions.v2, const/enum numeric-value
  equality, type incl. integer spelling, schemars format ranges
  on source text, minimum/maximum/exclusive/multipleOf,
  minLength/maxLength in code points, pattern via ECMA-subset
  backtracking engine (unanchored, classes/quantifiers/groups/
  alternation, step budget; upstream pattern count is 0),
  items/minItems/maxItems/uniqueItems, required/properties/
  additionalProperties false|schema|true, allOf/anyOf/oneOf/not,
  boolean schemas; title/description/default/$schema annotation-
  only).
- [x] schema/precomputed/app-server-exports-{stable,experimental}
  .json.zst registry (sizes 186,613 / 201,075, SHA-256, frame
  header parsed only: magic 0xFD2FB528, descriptor 0x00 = no FCS,
  not single-segment, no checksum, dictionary-ID flag 0 (no
  dictionary reference), window descriptor 0x68 = windowLog 23 /
  8 MiB) + precomputed_exports.rs semantics: PrecomputedExports
  {typescript,json_schema,internal_json_schema} BTreeMap decode,
  load error contexts verbatim, decompression via
  Codex_rollout_filesystem.zstd_decompress CLI child, validated_relative_
  path wording, write_typescript_exports index/header-strip plan,
  trim_trailing_line_whitespace, GenerateTsOptions defaults,
  stable/experimental selection per entry point. Payloads were
  not decompressed this round (hard rule: no big-file runs).
- [x] Typed codec generator semantics over round-8 tables: plans
  for all 849 TS types + 1,221 Python classes (472 Python-only
  included) generated from field/class mappings; decode/encode
  execute pydantic v2 semantics at JSON value level (declaration
  field order, populate_by_name alias-wins, missing -> "Field
  required", null vs absent vs default, extra forbid/allow/
  ignore with extra_forbidden wording, RootModel transparency,
  exclude_none encode), open-enum _missing_ minting (5 enums,
  allow_empty only CodexErrorInfoValue, non-string/empty ->
  error, minted _name_=_value_=wire), AgentMessageModeration
  model_validator display fallback executed against the embedded
  AgentMessageDisplay schema, minimum -> Field(ge=) constraint.
- [x] 11 ts_number fields resolved against JSON Schema: 5 exact
  integers (indices uint32[], RequestId int64, min/maxLength
  uint32, autoResolutionMs uint64), 3 double (elicitation
  minimum/maximum/default), 3 arbitrary numbers (JsonValue,
  Analytics/Config extra values) -- 11 rows in
  ts_number_resolutions with schema evidence; codec decodes exact
  integers from source text, never via float. The round-8 float
  field types themselves are unchanged (integrator may retype).
- [x] SDK surface registry: sdk/typescript/samples (4),
  sdk/python/examples (35), sdk/python/docs (3),
  sdk/python/notebooks (1) = 43 files with imports, Codex/Thread/
  Turn symbols, method-call surface, markdown headings, notebook
  cell count. Behaviour stays with appserver/cli tracks.

Reuse (iron rule): Codex_json.t (ococ lib/json.ml value shape,
source-text numbers keep int64/uint64 exact); zstd bulk decode
reuses Codex_rollout_filesystem CLI-child pattern (ococ has no zstd);
shared types/plans reuse round-8 mapping tables, no duplication.
ococ lib/codemode_schema.ml / lib/schema_contracts.ml are opencode
schema semantics, not codex app-server JSON Schema/pydantic, so
the engine is new; no dune dependency on the ococ library.

Remaining long tail (honest list):
- Precomputed payloads not decompressed/compared against the
  on-disk schema/typescript trees (deferred verification; frame
  structure + write semantics transcribed, contents registered
  by size/SHA-256 only).
- Codec plans validate field presence/null/unknown at value
  level; nested typed field validation recurses through the
  JSON Schema validator, not through per-type OCaml record
  constructors (849+472 record-level codecs not generated).
- Pydantic error wording beyond missing/extra_forbidden/
  none_not_allowed/model_type is generic; per-type messages
  (int_parsing, string_type, union_tag_invalid...) not
  transcribed. populate_by_name both-spellings-present alias-
  wins follows pydantic v2 alias-first lookup.
- pattern engine is an ECMA subset (no backreferences,
  lookahead, unicode property escapes); upstream uses no
  pattern, so this is completeness only. format assertions
  beyond schemars numeric formats are annotation-only.
- ts_number OCaml field types remain float in
  codex_generated_schema; precision closure is the resolution
  table + exact codec, retyping is integrator-visible.
- SDK samples/examples/docs/notebooks registered as surface
  only; their runtime behaviour and sdk/python tests +
  sdk/typescript tests remain untranscribed.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 10 (T2 protocol): precomputed payload + record codecs + pydantic wording + ECMA pattern + ts_number retype + SDK tests

New modules codex_precomputed_payload (1,708 lines) +
codex_pattern_ecma (753) + codex_record_codecs (2,296) +
codex_sdk_samples_tests_registry (131) = 4,888 new lines, dune module list
+4. `dune build -j 2 occx/lib/protocol` OK (compile sanity
only; hard rule until 2026-12-24 07:36 CST, no network/
login/dialogue testing, no debugging; TMPDIR was a
protocol-local temp dir, removed after, because /tmp tmpfs
was 100% full with other tracks' build dirs). Only
occx/lib/protocol/ touched; no commit/push.

- [x] Precomputed payload deepening: zstd frame block
  structure parsed header-only for both archives (stable
  186,613 bytes / 50 compressed blocks, experimental
  201,075 / 58, single frame, end offset == file size, no
  skippable frames/checksum/epilogue; per-block offset,
  last flag, type, block-size field, payload bytes) --
  payloads still not decompressed (hard rule). On-disk
  tree content registry: schema/typescript 851 files
  (96 root + 754 v2 + 1 serde_json, 506,461 bytes, 9,656
  lines) + schema/json 335 (37 root + 2 v1 + 296 v2,
  4,374,588 bytes, 172,504 lines), per file kind/bytes/
  lines, three SHA-256 digests (raw, collect_export_files_
  recursive CRLF->LF normalization = exact archive byte
  shape, read_file_bytes fixture normalization: .ts header
  stripped + CR/CRLF->LF, .json canonicalize_json sorted
  keys / sortable-array sort + pretty reserialize),
  generated-header flag, declared export, re-export count,
  imports. Decompress-and-compare semantics transcribed
  executable: normalize_export / normalize_ts_fixture /
  canonicalize_json (schema_array_item_sort_key rules,
  compact-serialization tie-break) / compare_map
  (Only_in_archive/Only_in_tree/Content_differs first-diff
  byte/Identical, BTreeMap union order) / compare_payload
  (internal map shape-only: stable generated-to-tempdir,
  experimental empty), expected stable key sets from the
  registry, write_precomputed_exports plan (field order
  typescript/json_schema/internal_json_schema, zstd level
  19, serialize/compress/write contexts verbatim),
  schema_fixtures generation/env/files_recursive semantics
  in module header (ensure_empty_dir, experimental writes
  archive only, CODEX_APP_SERVER_SCHEMA_* env wording,
  symlink-following walk, sorted results).
- [x] Record-level codec constructors, batched generation:
  849 TS types (root 95 / v2 753 / serde_json 1; shapes
  record 558, literal_union 147, tagged_union 47, map 36,
  union 22, literal 16, intersection 11, alias 10, array 2)
  + 472 Python-only classes (base_model 457, root_model 8,
  enum 6, open_enum 1) = 1,321 lazy named constructors in
  (source, shape/kind) batches chunked at 128, each with
  decode/encode executing typed per-field validation
  recursing into nested record/union/enum/root codecs
  (depth cap 64, recursion_loop wording), discriminated
  union tag dispatch via variant_mappings payload types.
- [x] Pydantic error wording per type: 70-entry catalog
  (missing, extra_forbidden, model_type, dict/list/tuple/
  set/frozenset_type, string_type/too_short/too_long/
  pattern_mismatch, int_type/int_parsing/int_from_float/
  int_parsing_size, float_type/float_parsing, bool_type/
  bool_parsing, none_required, literal_error, enum,
  union_tag_invalid/union_tag_not_found with expected-tags
  rendering, greater/less_than(_equal), multiple_of,
  too_short/too_long, value_error, assertion_error,
  json_invalid/type, finite_number, recursion_loop, plus
  url/uuid/date/datetime/decimal/complex/timezone/frozen/
  argument family), template ctx rendering, lax-mode
  coercion semantics (int/float/bool string parsing,
  integral-float int, bool-as-int), ValidationError
  display rendering (loc, msg [type=, input_value= py-repr,
  input_type=], errors.pydantic.dev/2.13/v/{type} line;
  pyproject pydantic>=2.12, uv.lock 2.13.4/core 2.46.4).
- [x] Pattern engine ECMA completion (codex_pattern_ecma):
  capturing/named groups, backreferences \1-\9 and
  \k<name>, lookahead/lookbehind positive+negative, \b/\B
  (ASCII word definition), \xHH \uHHHH \u{H...} \cX legacy
  octal, negated class escapes inside classes, []/[^]
  empty-class semantics, unicode property escapes
  \p{...}/\P{...} (general categories, binary properties,
  gc=/sc= forms for common scripts), flags i/m/s/u/y/g/d
  parsing with duplicate/invalid wording, simple case
  folding, multiline anchors, dotAll, sticky, captures in
  match result. Round-9 subset engine unchanged.
- [x] ts_number retyping semantics: migration contract for
  the 11 fields (uint32 -> int64 range-checked x3, int64
  x1, uint64 -> uint64_text source text x1, double ->
  float x3, arbitrary_number source text x3), retyped
  decode/encode via round-9 exact codec, float->retyped
  refusing >2^53/non-integral loss, retyped->float exactness
  check. Field types in codex_generated_schema still float
  (integrator applies the migration).
- [x] SDK samples/tests surface: 84 files registered
  (ts samples 4, ts tests 18, py examples 35, py tests 23,
  py docs 3, py notebooks 1) with imports, declared test
  names (206 pytest def test_*, 95 jest it/test names),
  classes, pytest fixtures/marks, jest modifiers, Codex/
  Thread/Turn symbols, .method( call surface. Behaviour
  stays with appserver/cli tracks, not executed.

Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape,
source-text numbers exact), round-9 plans/presence
semantics and utf8_decode/re_class_matches, round-8/9
mapping tables and ts_number resolutions, zstd CLI-child
pattern for bulk decode. ococ has no codex precomputed/
pydantic/ECMA/SDK-test semantics; no dune dependency on
the ococ library.

Remaining long tail (honest list):
- Precomputed payloads still not decompressed/compared
  against the trees (compare semantics + registry digests
  ready; execution is verification, deferred by hard rule).
  Internal_json_schema contents unregistered (no on-disk
  tree; shape/emptiness only).
- Record codecs validate typed fields and recurse, but
  encode does not re-validate nested typed values, union
  smart-mode branch choice is first-match, and Field(ge=)
  bounds from schema minimum are catalogued, not wired per
  field (constraint not in plan field rows).
- Pydantic wording for types absent from v2_all (url/uuid/
  date/...) is catalog-only; input_value repr truncation
  for very large inputs not modelled.
- ECMA property tables are range approximations for major
  categories/scripts; v-flag class set notation (&&, nested
  classes) not implemented; upstream pattern count is 0.
- ts_number OCaml field types remain float pending
  integrator retype; SDK test/sample behaviour unexecuted.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 11 (T2 protocol): long-tail clearing

New module codex_precomputed_export_pydantic_plans (1,689 lines), dune
module list +1. `dune build -j 2 occx/lib/protocol` OK
(compile sanity only; hard rule until 2026-12-24 07:36
CST, no network/login/dialogue testing, no debugging, no
compare execution; TMPDIR was a protocol-local temp dir,
removed after, because /tmp tmpfs was again 100% full).
Only occx/lib/protocol/ touched; no commit/push.

- [x] Precomputed decompress-compare plan semantics
  deepened (plan only, compare NOT executed): ordered
  9-step stable/experimental plan (select archive ->
  decode_all -> from_slice -> validated_relative_path ->
  write typescript/json/internal -> collect == map ->
  fixture compare) with upstream contexts verbatim,
  cs_executes=false on every step; frame registry summary
  derived from round-10 header parse (block-kind census,
  last-block offset, single-frame flag); digest-first
  compare classifier over registry tf_sha256_export
  (identical / only-in-archive / only-in-tree / differs,
  triage sort structural-drift-first, pass = no drift,
  mirroring assert_eq! BTreeMap equality).
- [x] internal_json_schema shape registry: stable =
  exactly one entry RolloutLine.json (export.rs
  write_json_schema::<RolloutLine>, no namespace,
  sort_all_objects + pretty), required [timestamp],
  ordinal uint64 optional/skip-if-none, flattened
  RolloutItem with its 13 variants registered;
  experimental = empty map. Shape verdict function
  (ok / unexpected keys / missing keys). Contents still
  unregistered (no on-disk tree; archive not opened).
- [x] Record codec encode nested validation + union
  smart-mode: smart_union_choose (exact-kind branch beats
  coercion regardless of order, left-to-right among exact,
  first coercion otherwise, all-branch errors when none
  match; Any never exact) over RC.validate_type;
  validate_type_smart; encode_typed with model_dump
  semantics (by_alias/exclude_none upstream client.py
  defaults, plain dump does not re-validate,
  eo_revalidate walks nested typed fields recursively,
  eo_strict rejects coercion-only scalar kinds);
  decode_typed = round-10 decode + smart union + bounds.
- [x] Field bounds per-field wiring: registry of all 83
  v2_all Annotated Field-bound fields (ge=0 x80, ge=1 x2,
  RootModel str min/max_length=4; no le/gt/lt/
  multiple_of/pattern upstream), keyed (owner, wire) with
  python-field fallback; check_field_bounds applied in
  decode_typed and encode_typed revalidation, pydantic
  error types (greater_than_equal, string_too_short...)
  with ctx; null/absent skipped.
- [x] Pydantic absent-type wording made executable:
  validators for AnyUrl/UUID/date/datetime/time/Decimal/
  complex/bytes/Callable (+ frozen registered) with
  catalog wording (url_parsing, uuid_parsing,
  date_parsing, datetime_from_date_parsing, time_parsing,
  decimal_parsing, complex_str_parsing...), spec registry
  noting none occur in v2_all. input_value truncation
  modelled: display repr capped at 50 chars with "..."
  (errors() keeps full input), render_validation_error_
  truncated; exact pydantic-core cap not re-verified
  (no execution allowed).
- [x] ECMA v-flag class set notation: flags_v_of_string
  (u+v SyntaxError wording, duplicate v, v implies
  unicode), recursive-descent class-set parser (union
  juxtaposition, && intersection, -- subtraction, no
  mixing/doubling, nested [^...] classes, \q{...} string
  literals with | alternatives, property-of-strings names
  registered, reserved punctuators must be escaped,
  single-code-point range endpoints, \d\w\s\p operands
  reusing round-10 property tables), code-point evaluator
  + string-alternative extraction. Upstream pattern
  count remains 0.
- [x] ts_number retype registry (status登记): 11 sites
  with current ts_number(float) type, target type,
  per-precision integrator action, lossy-today flag
  (8 of 11; 3 double keep float), conversion refusal
  matrix. Field types in codex_generated_schema remain
  float pending integrator (contract).
- [x] SDK test/sample behaviour surface: 84 files with
  describe names, env vars read/set (CODEX_HOME,
  CODEX_EXECUTABLE, CODEX_EXEC_PATH, CODEX_PYTHON_SDK_DIR,
  RUN_REAL_CODEX_TESTS, GH_TOKEN, RUNNER_TEMP, PATH),
  assertion counts (782 total expect/assert/raises),
  capability markers (temp_home 25, login_auth 22, mock
  21, timeout 14, sse_stream 14, network 13, fs_write 9,
  http_server 8, spawn_child 8, skip_guard 2), join-gap
  check against round-10 surface registry. Behaviour
  unexecuted (appserver/cli tracks + hard rule).

Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape),
round-10 precomputed registry/compare, record-codec
validate_type/plans/catalog/ts_number migrations,
schema-semantics codec plans + encode/decode_record,
pattern-ecma property tables, sdk_surface registry. ococ
has no codex precomputed/pydantic/ECMA-v/SDK semantics;
no dune dependency on the ococ library.

Remaining long tail (honest list):
- Precomputed payloads still not decompressed/compared
  (plan + digest classifier ready; execution is
  verification, deferred by hard rule). Internal schema
  contents unregistered beyond shape (single
  RolloutLine.json entry expected).
- Smart-union exactness is a kind-level heuristic for
  named model/enum branches (validation decides; exact
  preference among two model branches is left-to-right).
  Encode revalidation is opt-in mirroring model_dump;
  plain dump intentionally does not re-validate.
- Pydantic absent-type validators are lax-shape checks
  (url/date/time grammars simplified); input_value
  truncation cap (50) modelled, not core-verified.
- ECMA property tables remain range approximations;
  property-of-strings (\p{RGI_Emoji}...) registered by
  name only, no string-set contents; v-class matching is
  code-point + \q alternatives, not full string matching
  in the pattern engine.
- ts_number OCaml field types remain float pending
  integrator retype; SDK behaviour unexecuted.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 12 (T2 protocol): live interpreter + goldens + zstd flag fixes

New module codex_regexp_pydantic_interpreter (3,443 lines), dune module
list +1; codex_zstd_entropy +54 net. `dune build -j 2
--build-dir ~/.cache/occx-protocol-r12 occx/lib/protocol`
OK incl. selfcheck executable (compile sanity only; hard
rule until 2026-12-24 07:36 CST, no network/login/dialogue
testing, no debugging, no compare/golden execution;
TMPDIR redirected under ~/.cache because /tmp tmpfs was
again 100% full). Only occx/lib/protocol/ touched; no
commit/push.

- [x] Provider flag, zstd semantics核对修正 in
  codex_zstd_entropy: sequences_parse_header count decode
  0x7F00 partition -- 2-byte form is ((byte0-0x80) lsl 8)
  + byte1 with NO bias (was +0x7F00, wrong), 3-byte form
  byte1+(byte2 lsl 8)+0x7F00 exactly (was +0x7F00+0x100,
  wrong); canonical ranges tile [0,0x17EFF] (0 / 1..127 /
  128..0x7EFF / 0x7F00..0x17EFF), non-canonical small
  2-byte counts accepted as libzstd does; encoder inverse
  sequences_encode_count + partition/boundary tables.
  Frame checksum is (XXH64 lsr 11) land 0xFFFFFFFF
  (bits 11..42, RFC 8878/libzstd), NOT the low 32 bits
  (was low-32, wrong); frame_checksum_of_hash split out.
- [x] Live interpreter本体: ECMA pattern interpreter with
  v-flag classes as string-matching atoms (alternation,
  capturing/named groups, backreferences, lookahead/
  lookbehind, greedy/lazy quantifiers over multi-code-
  point classes, anchors, \b/\B, dot, \p atom), class-set
  algebra over strings (union/intersect/subtract member
  ends longest-first, negated-class-contains-strings and
  \P{property-of-strings} early errors, \q escapes,
  \x/\u range endpoints).
- [x] ECMA property-of-strings contents: all 7 RGI sets
  generative (basic emoji presentation + FE0F text bases,
  modifier base+1F3FB..FF, RI flag pair, 1F3F4 tag
  sequence, keycap, ZWJ component chains, RGI union) with
  end-position matchers + whole-string membership.
- [x] Smart-union exactness tiers (exact/near/coerced/
  Any/no-match): bool-vs-int subclass, float-spelling vs
  integer-spelling, Literal hit, container kind, named
  enum string exact, named model required-fields +
  Literal discriminator tag exact/near/no-match,
  Annotated unwrap, T|None error collapse, branch-index
  loc tagging; validation authoritative via RC.
- [x] Pydantic validators strict grammars: URL (scheme/
  userinfo/host domain|IPv4|[IPv6]/port<=65535/percent-
  encoding/host-required schemes/2083 cap, HttpUrl scheme
  check), UUID canonical+version+variant, date/datetime/
  time with civil epoch arithmetic + offset forms +
  leap-second rejection, Decimal exact tuple + max_digits/
  places/whole checks, complex grammar, timedelta ISO
  8601, IPv4/IPv6; catalog wording retained.
- [x] ts_number语义 live on source text: strict JSON
  number grammar, arbitrary-precision exact compare/
  normalize/render, per-precision range proofs (uint32/
  int64/uint64 bounds), double-holds-exactly via shortest
  round-trip, per-site decode (float-lossy flag) / encode
  over the round-11 11-site registry. Field labels remain
  float pending integrator retype (contract).
- [x] 精度边角: serde_json Value equality representation-
  sensitive numbers (1 <> 1.0, -0.0 == 0.0 float class,
  duplicate keys last-wins, object key-set equality),
  BTreeMap byte order, Ryu JSON float shape (.0 kept,
  NaN/inf -> null), integer boundary table.
- [x] Precomputed比对 live interpreter (transcribed, NOT
  executed): collect_export_files_recursive /
  read_schema_fixture_subtree over real directories with
  upstream contexts, assert_json_export_trees_match
  (keys + per-path Value equality + parse contexts),
  compare_precomputed_live / decompress_compare_live
  end-to-end, validated write plan, filter_ts/filter_json
  (export_user_verification.rs) with export.rs ScanState/
  split_top_level/split_type_alias/discriminator helpers.
- [x] Crate goldens语义: all 10 tests of
  app-server-protocol (precomputed_exports_tests 2,
  schema_fixtures_tests 5+1 ignored writer,
  export_user_verification_tests 2) registered with
  assertions; verdict functions incl.
  assert_schema_trees_match panic wording + LCS unified
  diff (fixture/generated headers), ts-options,
  ConfigRequirements/PathUri, bundled DynamicToolCall
  Response $ref/pointer required check, verification
  ts/json, write-from-env contract. Not executed.

Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape),
schema-semantics utf8/plans/precomputed decode, pattern-
ecma property tables/flags, longtail class-set/registry,
record-codecs validate_type/catalog, precomputed-payload
compare/normalize. No dune dependency on ococ.

Remaining long tail (honest list):
- Precomputed compare/goldens transcribed as live
  functions but still NOT executed (hard rule); internal
  schema contents beyond shape unregistered.
- Basic-emoji/modifier-base ranges block-rounded in
  pictograph planes (sequence structure exact; per-code-
  point emoji-data tables not transcribed).
- Smart-union tiers are pydantic-core-shaped heuristics
  for named branches beyond discriminator/required
  fields; encode revalidation still opt-in (model_dump).
- URL IDNA/punycode host rewriting and Decimal context
  rounding not modelled; input_value truncation cap
  still modelled (50), not core-verified.
- ts_number OCaml field types remain float pending
  integrator retype; SDK behaviour unexecuted.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 13 (T2 protocol): generator bodies + precomputed + goldens + precision

New module codex_schema_generator_facade (6,513 lines), dune module
list +1; protocol *.ml total 93,615 lines. `dune build -j 2
--build-dir ~/.cache/occx-protocol-r13/build
occx/lib/protocol` OK incl. selfcheck executable (compile
sanity only; hard rule until 2026-12-24 07:36 CST, no
network/login/dialogue testing, no debugging, no compare/
golden execution; TMPDIR/build-dir under ~/.cache because
/tmp tmpfs was 100% full). Only occx/lib/protocol/ touched;
no commit/push. STUB markers in new module: 0.

Task areas cleared (逐 COVERAGE 登记项):
- [x] 生成 schema 体 TS: export.rs (cfg(test) generation
  body) TS filtering transcribed as tree transforms --
  ScanState/Depth (angle clamp asymmetry, comment/string
  states), split_type_alias/type_body_brace_span/
  split_top_level(_multi), parse_property(_name),
  extract_discriminator_from_arm, prune_unused_type_
  imports (single-name imports only, substring usage),
  filter_request_ts_contents, filter_experimental_type_
  fields_ts_contents, filter_experimental_ts_tree
  (request unions -> per-file fields + user-verification
  filter -> remove experimental type entries),
  trim_trailing_line_whitespace, header prepend,
  index_ts_entries/generate_index_ts_tree (EventMsg
  excluded, v2 barrel).
- [x] 生成 schema 体 JSON Schema: build_schema_bundle
  (namespace routing, forced-namespace ref rewriting,
  SPECIAL/IGNORED definitions, v1-dir no-route rule),
  build_flat_v2_schema (shared root definitions + non-v2
  transitive deps, title V2, ref-prefix rewrite + both
  ensure checks with upstream wording), annotate_schema/
  variant lists (generated titles, collision panic
  wording + collision key, discriminator titles),
  write_json_schema transform (ClientRequest/
  ServerNotification/DynamicToolCallResponse special
  cases, CodexErrorInfo open-ended, emittedAtMs replace,
  numbered-collision panic, v1 allowlist, file path/
  pretty text), filter_experimental_schema (root/
  definition fields, method-variant pruning const+enum
  forms, definition removal, user-verification filter),
  sort_all_objects + serde_json pretty formatter.
- [x] experimental registry: 86 experimental client
  methods with param/response type entries (stable_schema
  wins, Option<()> params kept), server lists empty,
  94 ExperimentalField inventory entries (snake_to_camel
  field names, macro semantics), 5 enum-variant gates,
  derive presence rules (Option/collection/bool/always),
  nested/blanket delegation, required-message wording.
- [x] 生成 schema 体 Python: update_sdk_artifacts.py body
  -- flatten_string_enum_one_of, normalize_open_ended_
  enum, py variant naming/annotate (x-title move, title
  rewrite/drop rules, collision RuntimeError), email-
  nullable + guardian path wrappers + ThreadItem timing
  merge + required relaxations + ReviewDelivery/
  CodexErrorInfo handling, normalized bundle text
  (json.dumps indent=2 sort_keys ensure_ascii), datamodel-
  codegen flag list verbatim, post-passes (inline-media
  renames, legacy alias, open enums incl. ReasoningEffort/
  ThreadSource bodies, display fallback validator,
  timestamp normalization), notification registry
  generation (specs/turn-id classification/tuple source/
  full file render), public-API field tables, camel_to_
  snake executable.
- [x] 生成 codec 体: descriptor AST -> schemars JSON
  Schema rendering (struct/enum tagging shapes, formats,
  unsigned minimum, anyOf-null Option, definitions
  document), ts-rs TS rendering (bigint/number split,
  optional vs optional-nullable, index-signature maps,
  imports + file render), datamodel-codegen Python
  rendering (BaseModel/Enum/RootModel, alias/title Field,
  populate_by_name/extra-forbid config), serde codec
  decode/encode over descriptors (missing/unknown/
  duplicate wording, deny-unknown, defaults, skip-if-none,
  flatten merge, exact integer range checks, untagged
  first-match).
- [x] precomputed 比对语义深化: runtime write plans
  (validated_relative_path incl. CurDir rejection,
  typescript index/header rules, prettier plan + contexts,
  generate_ts plan), internal RolloutLine schema
  construction (envelope oneOf over 13 variants, ordinal
  anyOf-null, annotate + pretty text), per-map diff
  classification (identical/only-archive/only-tree/
  header-only/index-only/content+first-byte), experimental
  superset verdict. Compare still NOT executed.
- [x] crate goldens 语义: export.rs 9 tests as verdicts
  (optional-nullable full scanner with legacy envelopes/
  allow stems/legacy sites + panic wording, experimental
  retention, bundle/flat-v2 checks, 3 TS field-filter
  shapes, generate_json stable/experimental) +
  experimental_api derive 5 tests. Not executed.
- [x] 精度边角 serde: strict parser (grammar, duplicate
  last-wins, number storage classification i64/u64/f64,
  -0 -> 0, overflow -> f64 / number out of range,
  recursion limit 128, surrogate rules, control-char/
  trailing-comma/key/colon/comma error wording with
  line/column), escape table, Number is/as semantics.
- [x] 精度边角 ryu: shortest-digit generation + pretty
  rendering (plain -4<=e<16 with .0, scientific d[.ddd]e<e>
  no plus), f32 rounding simulation + shortest f32,
  serde_json null for NaN/inf. (Supersedes r12 ryu_json_
  float shape, which started at precision 15 and kept
  %g exponent spelling.)
- [x] 精度边角 ECMA: Number::toString spec cases
  (21/-6 thresholds, signed exponent), parseFloat/
  parseInt grammars, UTF-16 length/codeUnitAt, replace
  $ substitutions ($$/ $&/ $`/ $'/ $n/ $nn/ $<name>),
  AdvanceStringIndex + lastIndex rules.
- [x] 精度边角 zstd: window descriptor formula, FCS/
  dictionary-ID field sizes + frame header encode
  (single-segment/FCS classes), block header encode/
  decode + types, skippable frame encode/magic range,
  dictionary format registry, repeat-offset/code bounds,
  accuracy-log/table-log caps, checksum via ZE.

Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape,
source-text numbers), r12 scan/filter/golden shapes +
serde_value_equal, precomputed-payload normalize/compare,
schema-semantics utf8_decode, longtail RolloutItem
registry, zstd-entropy frame checksum. ococ codemode_
schema/schema_contracts are opencode schema semantics,
no codex export/codegen/precomputed body to reuse; no
dune dependency on the ococ library.

Remaining long tail (honest list):
- Precomputed compare/goldens still NOT executed (hard
  rule); internal RolloutLine payload definition schemas
  are referenced by name, their bodies belong to owning
  types (envelope construction transcribed).
- Generator bodies are descriptor/tree interpreters:
  schemars/ts-rs/datamodel-codegen per-type attribute
  surface beyond the descriptor (ts(type=...), schemars
  rename/with, pydantic Field constraints from schema
  keywords) is recorded in earlier rounds, not re-derived
  here; prettier/ruff formatting stays external.
- Ryu digit generation uses printf correctly-rounded
  search (same shortest digits, not the Ryu table
  algorithm); serde error columns follow the peek-index
  convention and are not core-verified by execution.
- zstd match-length base/extra table and sequence
  bitstream initial-state/extra-bit order still not
  transcribed (not derivable from the codex tree; bulk
  decode stays with the system zstd CLI child). Provider
  track ml_bases (58 entries) disagrees with ml_max_code
  52 and was not adopted.
- Prior long tail unchanged: ts_number field types float
  pending integrator retype, SDK behaviour unexecuted,
  permissions Windows/glob + enforcement projection,
  compression true async concurrency, IDNA UTS46 tables,
  Retry-After RFC850/asctime, redact Unicode word table,
  SQLite execution_time/quick-check interrupt, Op
  CodexResult string wording, emoji-data per-code-point
  tables, smart-union named-branch heuristics, URL IDNA,
  Decimal context rounding, input_value truncation cap.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 14 (T2 protocol): live body + permissions Windows/enforcement + precision + crate goldens

New modules codex_zstd_frame_codec (811 lines) +
codex_permissions_enforcement (930) +
codex_httpdate_decimal_idna_archive (949) +
codex_crate_goldens_registry (1,387) = 4,077 new lines, dune
module list +4; each new file <= 2,000 lines (reviewed).
`dune build -j 2 --build-dir ~/.cache/occx-protocol-r14/build
occx/lib/protocol` OK incl. selfcheck executable (compile
sanity only; hard rule until 2026-12-24 07:36 CST, no
network/login/dialogue testing, no debugging, no compare/
golden execution; TMPDIR/build-dir under ~/.cache because
/tmp tmpfs was 100% full). Only occx/lib/protocol/ touched;
no commit/push. STUB markers in new modules: 0.

Task areas cleared (逐 COVERAGE 长尾登记项):
- [x] live 本体语义: zstd sequence FSE bitstream closed --
  match-length base/extra-bits table (codes 0..52, max match
  131074), offset code inverse, sequences bitstream decode
  (initial states LL/OF/ML, extra bits OF/ML/LL, state
  updates LL/OF/ML, last sequence no transition, tail
  padding check) and encode as exact inverse (backward
  predecessor-cell walk per table), sequences section
  decode/encode with RLE/predefined/FSE-described table
  choice, compressed-block decode (literals + sequences +
  execution, carried Huffman/tables), whole-frame live
  decode (raw/RLE/compressed blocks, block-max bound,
  skippable + concatenated frames, dictionary seeding with
  ID check, window prefix, FCS exactness, XXH64 checksum
  verify), spec-valid frame encode (raw blocks / one
  compressed block, FCS forms, optional checksum).
  Production bulk decompress stays on the CLI child;
  the live body is the semantic reference.
- [x] permissions Windows/glob + enforcement projection +
  symlink depth: PathConvention inference/segments, Windows
  normalize/identity (ASCII case-insensitive)/starts-with/
  depth/filesystem-root, windows_deny_read_glob_scan
  verbatim, Windows glob match over both separators,
  FileSystemPolicyProjection/RootResolution/
  ResolvedFileSystemPermissions with resolve_for_enforcement
  (PreSandboxExecutable optional-read flip verbatim) and
  resolve_for_linux_mounts (unassigned reads), target.rs
  (for_approved_command, unreadable roots/globs with
  context, validate_context_paths wording verbatim),
  deny_read_validator.rs (first readable path beats missing
  required deny), local_aliases metadata case-alias as pure
  function with case-sensitivity probe injected,
  normalize_effective_absolute_path ancestor walk,
  normalize_system_aliases top-level-only rule,
  componentwise canonicalize, dedup/sorted roots.
- [x] 精度边角: httpdate three formats strict (IMF-fixdate/
  RFC 850 two-digit-year/asctime, civil epoch arithmetic,
  leap-second clamp, weekday not cross-checked) wired into
  Retry-After; Decimal context rounding (quantize with
  precision check, apply-context, rust_decimal round_dp,
  eight rounding modes incl. 05UP, normalize, render);
  IDNA UTS46 mapping (deviation ß/ς/ZWJ/ZWNJ transitional
  vs nontransitional, fullwidth, ideographic stops,
  ignored default-ignorables) + label validity + punycode
  decode + domain_to_ascii; tar pax sparse 0.0/0.1 forms +
  SCHILY.xattr/acl records; gzip FEXTRA subfield walk +
  BGZF BC block size; SQLite execution_time typed
  nanosecond stamp; Op CodexResult typed wrapper +
  string conversions for integrator rewire.
- [x] crate goldens 语义: full unit-test registry for the
  four owned crates at 52baeae (protocol 399, history 44,
  rollout 199, app-server-protocol 394 = 1,036 tests over
  90 files, name by name), assert_eq/assert panic wording,
  golden compare classification with first-differing-line,
  env-gated fixture writer contract, verdict-coverage audit
  table against rounds 12/13. Not executed.

Reuse (iron rule): entropy primitives from
Codex_zstd_entropy (r6/r7), frame header from
Codex_rollout_filesystem, POSIX policy engine/glob from
Codex_protocol_auxiliary_types, entry types from Codex_models,
punycode encode/UTF-8/CodexErr from
Codex_protocol_error_state_decisions, decimal tuple from
Codex_regexp_pydantic_interpreter. ococ has no zstd/permissions-profile/
httpdate/decimal/IDNA code with codex semantics; no dune
dependency on the ococ library.

Remaining long tail (honest list):
- Precomputed compare/goldens and the 1,036 registered
  crate tests still NOT executed (hard rule); internal
  RolloutLine payload definition schemas referenced by name.
- Generator per-type attribute surface beyond descriptors;
  prettier/ruff formatting external. Ryu table algorithm
  vs printf search; serde error columns not core-verified.
- ts_number field types float pending integrator retype;
  SDK behaviour unexecuted; compression true async
  concurrency (sequential batches, same outcomes).
- Full IdnaMappingTable ranges beyond deviation/common
  surface; redact Unicode word table range-approximated;
  emoji-data per-code-point tables; smart-union named-branch
  heuristics; input_value truncation cap modelled.
- SQLite quick-check interrupt (CLI child), macOS ACL /
  Windows private-directory guards predicate-only on Linux;
  bwrap/seatbelt argv/profile rendering is the sandbox
  track's, projection record here is its input.
- zstd dictionary training (COVER) not transcribed
  (libzstd surface codex never calls); encoder choices
  spec-valid, not byte-identical to libzstd level 3.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 15 (T2 protocol): emoji/IDNA/redact tables + smart-union/generator attributes + Ryu table algorithm + zstd COVER + remaining tail

New modules codex_unicode_emoji_tables (1,351 lines) +
codex_idna_mapping_table (1,841) +
codex_pydantic_smart_union_generator (1,148) +
codex_ryu_table_cover_trainer (978) +
codex_internal_schema_sdk_dump_semantics (689) = 6,007 new lines, dune
module list +5; each new file <= 2,000 lines (reviewed).
`dune build -j 2 --build-dir ~/.cache/occx-protocol-r15/build
occx/lib/protocol` OK incl. selfcheck executable (compile
sanity only; hard rule until 2026-12-24 07:36 CST, no
network/login/dialogue testing, no debugging, no compare/
golden execution; TMPDIR/build-dir under ~/.cache because
/tmp tmpfs was 100% full). Only occx/lib/protocol/ touched;
no commit/push. STUB markers in new modules: 0.
照抄登记 (user rule 2026-12-23: copy 1:1 first, masking
decisions later; values live in code, not in reports):
upstream/dependency embedded constants, error-message
wording, and documentation/schema endpoint strings that
occur in these modules are transcribed verbatim.

Task areas cleared (逐 COVERAGE 长尾登记项):
- [x] emoji-data 逐码点表: exact UTS #51 property ranges,
  Unicode 17.0 (Emoji 1,438 cps/151 intervals,
  Emoji_Presentation 1,219/81, Emoji_Modifier 5/1,
  Emoji_Modifier_Base 134/40, Emoji_Component 146/10,
  Extended_Pictographic 2,848/156); RGI sequence ends
  re-derived over exact tables, superseding round-12
  block-rounded ranges.
- [x] IdnaMappingTable 全区间: complete status tiling of
  U+0000..U+10FFFF (2,928 merged intervals: valid/ignored/
  mapped/deviation/disallowed/disallowed_STD3_valid) plus
  every mapping replacement (6,243 cps as 279 constant-delta
  runs + 3,762 explicit entries), Unicode 15.1.0;
  UTS46 process (map/NFC/split/validity/punycode/xn--
  round-trip/ToUnicode), CONTEXTJ registry, joiner virama
  predicate. NFC itself transcribed (canonical decomposition
  2,061 entries, combining-class 388 intervals, composition
  exclusions, Hangul algorithmic) at the same UCD version.
- [x] redact Unicode word 表: exact regex-crate \w union
  (Alphabetic+Mark+Nd+Pc+Join_Control, Unicode 17.0, 802
  intervals/149,366 cps), word-boundary predicates over
  UTF-8 offsets and code points, \s table; supersedes the
  round-5 broad-range approximation for adopters.
- [x] smart-union 命名分支: full named-branch scoring
  (discriminator decisive/eliminating, required/alias
  presence, unknown-field policy, per-field demotion, enum
  membership/open-enum fallback, RootModel root kind,
  sub-ordering inside tiers), discriminated-union dispatch
  table + union_tag_not_found/union_tag_invalid wording,
  input_value truncation cap named + hide_input rendering.
- [x] generator per-type attribute: upstream attribute
  census at 52baeae (serde/ts/schemars shapes counted over
  app-server-protocol + protocol), attribute text parser,
  serde rename_all eight rules + wire-name resolution, Rust
  type-expression parser for schemars(with)/ts(as),
  per-field fate (skip family, ts type/as/inline, schemars
  with/rename, alias/flatten/codec routes) with TS/schema
  field renders, per-type attributes (export_to, concrete,
  optional_fields, tagging, rename_all_fields,
  deny_unknown, transparent, title), pydantic Field
  constraints from JSON Schema keywords (Annotated render +
  predicates).
- [x] Ryu 表算法语义: Ryu digit generation proper (accept
  interval mm/mv/mp, lower-closer rule, even-boundary
  inclusivity, closer-candidate + roundEven tie-break)
  over exact bignum power-of-ten scaling, f64 + f32,
  pretty + scientific rendering; supersedes round-13
  printf precision search as the digit source.
- [x] zstd 字典 (COVER) 语义: COVER/fastCover parameters +
  defaults, d-mer frequencies (exact + hashed), segment
  scoring, greedy selection with frequency zeroing,
  content assembly (best segments last), optimize loop
  (split-point train/evaluate, parameter grid bounded by
  steps), shrink-dict regression, dictionary finalization
  (magic, dictID from content hash, Huffman weights
  length-limited 11 via package-merge, FSE tables from
  sequence statistics, repeat offsets), raw-content form.
- [x] COVERAGE 剩余项逐项清: RolloutLine payload definition
  registry (13 variants, wire tags, payload types, envelope
  schema + definitions list); prettier/ruff formatting
  semantics for generated subsets (width/indent/quote/
  trailing-comma rules as formatters); ts_number integrator
  retype edit plan over the 11-field registry; SDK
  model_dump/model_dump_json semantics (by_alias,
  exclude_none/unset/defaults, opt-in revalidation note);
  compression async queue state machine (FIFO order,
  flush barrier, backpressure, shutdown drain); SQLite
  quick-check interrupt registry (codes, sources, pragma
  shape); macOS ACL/Windows guard predicate registry;
  serde error position convention formalized; libzstd
  level-3 byte-identity parameter surface; sandbox
  projection input contract + extraction from round-14
  resolved permissions.

Reuse (iron rule): UTF-8 decode shapes from
Codex_json_schema_validator_codecs/Codex_protocol_error_state_decisions, RGI
structure from round 12, punycode encode/decode + label
shape from semantics/round 14, codec plans + validate_type
+ py_error + ts_number migrations from
schema-semantics/record-codecs, exactness tiers from round
12, descriptor AST + renderers + Ryu pretty/f32 rounding
from round 13, entropy writers + dictionary format + XXH64
from Codex_zstd_entropy, code tables from round 14 live,
RolloutItem variants from longtail, projection types from
round 14 permissions. ococ has no emoji-data/IDNA/NFC/
smart-union/generator-attribute/Ryu/COVER code with codex
semantics; no dune dependency on the ococ library.

Remaining long tail (honest list):
- Precomputed compare/goldens and the 1,036 registered
  crate tests still NOT executed (hard rule); SDK behaviour
  transcribed, unexecuted.
- IdnaMappingTable/NFC at Unicode 15.1.0 vs pinned
  idna_adapter/icu_normalizer possibly newer: code points
  assigned after 15.1 read disallowed here. Bidi validity
  (RFC 5893) and full CONTEXTJ joining-type tables
  registered by rule, not tabulated; spacing-mark (Mc)
  label-start check uses principal ranges.
- Ryu table entries are exact bignum powers, not the
  128-bit POW10_SPLIT constants; digit output is Ryu's by
  construction, constant-for-constant transcription of the
  split tables remains. serde error columns and
  input_value truncation cap modelled, not core-verified.
- COVER segment enumeration is exhaustive-window greedy,
  not libzstd's suffix-array enumeration; parameter-grid
  defaults (k derivation, evaluation estimator) modelled;
  trainer byte-identity not claimed. Encoder byte-identity
  with libzstd level 3 registered as parameter surface.
- ts_number retype is an edit plan; applying it edits
  Codex_generated_schema (integrator-owned, not this
  track). bwrap/seatbelt rendering stays sandbox track's.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 16 (T2 protocol): bidi/CONTEXTJ tables + Ryu POW10_SPLIT + COVER suffix array / zstd live encoder + goldens live bodies

New modules codex_idna_bidi_contextj (828 lines) +
codex_ryu_power_table (528) +
codex_cover_suffix_zstd_encoder (656) +
codex_goldens_runner_sdk_samples (603) = 2,615 new lines,
dune module list +4; each new file <= 2,000 lines
(reviewed). Protocol library 103,879 -> 106,494 lines
.ml. `dune build -j 2 --build-dir
~/.cache/occx-protocol-r16/build occx/lib/protocol` OK
incl. selfcheck executable (compile sanity only; hard
rule until 2026-12-24 07:36 CST, no network/login/
dialogue testing, no debugging, no compare/golden
execution; TMPDIR/build-dir under ~/.cache). Only
occx/lib/protocol/ touched by this track; no
commit/push. STUB markers in new modules: 0.
照抄登记 (copy 1:1 first, masking later; values in code
only, not in reports): upstream/dependency embedded
constants, error-message wording, env-var names, and
parameter tables in these modules are transcribed
verbatim (categories only).

Task areas cleared (逐 round-15 长尾登记项):
- [x] Bidi validity RFC 5893 tabulated + executable:
  full Bidi_Class assigned-interval table (1,510 merged
  intervals) + UAX #9 @missing defaults, rules 1-9
  predicate with per-rule failure, domain conjunction;
  wired into domain_to_ascii_checked (round 15 accepted
  check_bidi but never applied it).
- [x] CONTEXTJ joining-type tables: Joining_Type
  classification for Arabic/Syriac/Mongolian/Hebrew/
  join controls (right-joining letter set enumerated,
  transparent = marks), principal Joining_Group names,
  RFC 5892 Appendix A rules A.1-A.9 all executable
  (ZWNJ joining-context scan over transparent chars,
  ZWJ virama, Catalan/Greek/Hebrew/Katakana/digit
  rules), exact Mc spacing-mark table (182 intervals,
  452 code points) replacing principal ranges.
  Table version: Unicode 15.0.0 derived (newest complete
  derived set offline) vs round-15 mapping/NFC 15.1.0;
  delta cannot admit labels round 15 rejects.
- [x] Ryu POW10_SPLIT constant-for-constant: split and
  inverse-split entries generated from exact powers by
  the table generator's normalization (top-128, high
  bit set) over q -292..308 with audit registry/hex,
  umul128 32-bit-limb schoolbook, mulShift64,
  pow10BitsForIndex, log10Pow2/Pow5 fixed-point,
  decimalLength17, d2d interval scaling on the table.
  Digit source remains round-15 exact interval core
  (identical digits).
- [x] 精度边角 neighbours: serde_json error column
  model per ErrorCode offset adjustment + line/column
  computation; pydantic smart_repr truncation model
  (50-char cap, quoted strings, container recursion)
  over JSON values.
- [x] COVER suffix-array enumeration: prefix-doubling
  SA + Kasai LCP over sentinel-joined samples with
  boundary map, d-mer occurrences via SA interval,
  candidate segments from suffix positions, greedy
  selection with frequency zeroing, optimize parameter
  grid (d in {6,8} x k scalings, steps-bounded), accel
  evaluation subsampling, shrink + finalize wiring.
- [x] zstd live encoder本体: level cParams table
  1..19 transcribed, level-3 hash-chain match finder
  (hash4 prime, chain walk, lazy deferral, repeat-
  offset preference + offset-value encoding incl.
  literal-length-0 repeat-code shift), 128 KiB block
  splitting, raw/RLE/compressed choice by encoded
  size, whole-frame encode with checksum option over
  round-14 block encoder.
- [x] crate goldens live bodies: libtest-shaped runner
  over the 1,036-test registry (substring/exact filter,
  skip, ignored writer env gate, should_panic inversion
  + expected-substring wording, summary line + failure
  report shapes, per-crate audit), precomputed compare
  effect-fold over injected filesystem (collect,
  compare, report lines), payload decompress via
  round-14 frame decode, env-gated fixture writer body,
  SDK sample runner (network/login gates, spawn
  injected, assertion accounting, child env contract),
  compression worker body over round-15 queue (FIFO,
  flush release, outcome accounting).
- [x] ts_number retype application: source transform
  over generated-schema text with per-edit verdicts
  (applied/already/owner-not-found/field-not-found/
  ambiguous); integrator runs it on
  Codex_generated_schema, not edited here.

Reuse (iron rule): uts46/label/punycode + combining
class from rounds 14/15, exact bignum + interval digits
+ cover params/finalize/evaluate from round 15,
sequence/block/frame encode+decode from round 14 live,
golden registry/verdicts from round 14, compare from
round 12 + precomputed payload, retype plan + queue
from round 15 longtail. ococ has no IDNA/bidi/Ryu/
COVER/zstd-encoder/codex-golden code with codex
semantics; no dune dependency on the ococ library.
Module headers note sources.

Remaining long tail (honest list):
- Actual execution of goldens/precomputed/SDK against
  fixtures and spawn still deferred (hard rule); bodies
  + accounting transcribed, oracle/spawn injected.
- IDNA table version delta: bidi/Mc 15.0.0 derived,
  mapping/NFC 15.1.0, pinned idna_adapter 1.2.1 /
  icu 2.2 possibly newer; joining-type table covers
  CONTEXTJ scripts, not every script's full
  DerivedJoiningType; joining groups principal only.
- Ryu split entries generated, not literal constants
  in source; constant-for-constant audit registry
  provided for the verification pass. serde error
  columns + pydantic truncation modelled, not
  core-verified.
- COVER trainer / zstd level-3 encoder byte-identity
  with libzstd still not claimed (greedy shape,
  spec-valid choices; optimal-parser tie-breaking and
  entropy-table selection differ).
- ts_number retype transform not applied to
  Codex_generated_schema (integrator-owned);
  bwrap/seatbelt rendering stays sandbox track's.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 17 (T2 protocol): joining 全表 + Ryu 字面常量 + zstd optimal/entropy 选择 + differential 扫描清单登记

New modules codex_unicode_joining_tables (287 lines) +
codex_ryu_split_literals (327) +
codex_zstd_optimal_parser (576) +
codex_differential_scan_registry (302) = 1,492 new lines,
dune module list +4; each new file <= 2,000 lines
(reviewed). `dune build -j 2 --build-dir
~/.cache/occx-protocol-r17/build occx/lib/protocol` OK
incl. selfcheck executable (compile sanity only; hard
rule until 2026-12-24 07:36 CST, no network/login/
dialogue testing, no debugging, no compare/golden
execution; TMPDIR/build-dir under ~/.cache). Only
occx/lib/protocol/ touched by this track; no
commit/push. STUB markers in new modules: 0.
照抄登记 (copy 1:1 first, masking later; values in code
only, not in reports): upstream/dependency embedded
constants, error-message wording, env-var names, and
parameter tables in these modules are transcribed
verbatim (categories only).

Task areas cleared (逐 round-16 长尾登记项):
- [x] Joining 全表: complete DerivedJoiningType (506
  merged non-U intervals, every script) +
  DerivedJoiningGroup (211 intervals, 103 groups),
  Unicode 15.1.0 derived data -- same UCD version as
  round-15 mapping/NFC, removing the 15.0.0 skew for
  joining data. CONTEXTJ A.1/A.2 re-expressed over the
  exact table (A.3-A.9 delegate to round 16); census +
  delta-vs-r16 audit functions provided as code for the
  differential loop (not executed).
- [x] Ryu 字面常量: POW10_SPLIT/POW10_INV_SPLIT 601
  entries (q -292..308) as literal hex constants in
  source with per-entry bit lengths, mulShift64 on the
  literal entry, constant-for-constant audit vs round-16
  generation provided as code (not executed).
- [x] zstd optimal/entropy 选择: strategy registry
  (fast..btultra2), fixed-point bit-price model
  (literal/ll/ml/of/repeat prices from frequencies,
  static fallback), forward price-DP optimal parser
  (hash-chain + repeat candidates, all lengths priced,
  tie-break: lower price, then longer match/fewer
  sequences), FSE mode selection by estimated cost incl.
  repeat mode (round 14 chose by applicability, never
  repeat; ties repeat > predefined > RLE > described),
  literals-section selection (raw/RLE/Huffman new/
  repeat, 1 vs 4 streams), block-type choice, COVER
  tie-break contract. Byte-identity with libzstd still
  NOT claimed (candidate enumeration order + price
  refresh cadence modelled).
- [x] differential 扫描清单登记: 44 surfaces in
  codex_differential_scan_registry, mirrored in the
  table below; verdict accounting shapes (pass/diff/
  blocked/not-run). Registration only -- no comparison
  executed (hard rule).

Reuse (iron rule): joining_type variant + A.3-A.9 +
virama from round 16, uint128/mulShift64/generated
entries from round 16, cParams/hash4/match-length from
round 16, sequence codes from round 14, FSE/Huffman
tables from Codex_zstd_entropy, golden verdict shapes
from rounds 14/16. ococ has no IDNA/joining/Ryu/zstd-
optimal code with codex semantics; no dune dependency
on the ococ library. Module headers note sources.

### Differential 差异面扫描清单 (round 17 登记, 只登记不执行)

Upstream = codex 52baeae. Methods: oracle 字节 =
upstream binary/crate output byte-diff; mock SSE =
recorded stream replayed into both; 状态对比 = same
drive, persisted-state diff; golden 文件 = generated
files vs upstream goldens/fixtures.

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| protocol serde wire types | codex-rs/protocol/src/protocol.rs | Codex_protocol_types + Codex_event_payloads | oracle 字节 | none known |
| approvals wire types | codex-rs/protocol/src/approvals.rs | Codex_approvals | oracle 字节 | none known |
| permission profiles + intersection | codex-rs/protocol/src/permissions.rs + permission_profile_intersection.rs | Codex_permissions_enforcement | 状态对比 | Windows/glob enforcement modelled |
| config types | codex-rs/protocol/src/config_types.rs | Codex_config_types | oracle 字节 | none known |
| models + openai models | codex-rs/protocol/src/models.rs + openai_models.rs | Codex_models + Codex_openai_models | mock SSE | none known |
| items | codex-rs/protocol/src/items.rs + items/ | Codex_items | mock SSE | none known |
| history compaction + retained context | codex-rs/history/src/lib.rs + retained_context.rs | Codex_history | 状态对比 | none known |
| rollout JSONL envelope | codex-rs/rollout/src/lib.rs + recorder.rs | Codex_rollout + Codex_rollout_typed_payloads | golden 文件 | none known |
| rollout listing/search/session index | codex-rs/rollout/src/list.rs + search.rs + session_index.rs | Codex_rollout_filesystem | 状态对比 | none known |
| rollout compression (zstd frames) | codex-rs/rollout/src/compression.rs | Codex_cover_suffix_zstd_encoder + Codex_zstd_optimal_parser | oracle 字节 | libzstd via zstd 0.13.3/zstd-safe 7.2.4; encoder byte-identity not claimed |
| state sqlite schema + migrations | codex-rs/state/src/migrations.rs + runtime.rs | Codex_state_migrations + Codex_state_db | 状态对比 | sqlite version on oracle machine |
| state log db + telemetry shape | codex-rs/state/src/log_db.rs + telemetry.rs | Codex_state_db | 状态对比 | none known |
| app-server TS schema generation | codex-rs/app-server-protocol/schema/typescript/ | Codex_generated_schema | golden 文件 | ts_number retype not yet applied (integrator-owned) |
| app-server JSON schema generation | codex-rs/app-server-protocol/schema/json/ | Codex_json_schema + Codex_json_schema_validator_codecs | golden 文件 | none known |
| precomputed exports | codex-rs/app-server-protocol/src/precomputed_exports.rs + schema/precomputed/ | Codex_precomputed_payload + Codex_schema_codecs_precomputed | golden 文件 | zstd payloads: see compression delta |
| python SDK generated types | sdk/python/src/openai_codex/ | Codex_generated_python + Codex_sdk_types | golden 文件 | pydantic version on oracle machine |
| pydantic error wording + truncation | sdk/python (pydantic runtime) | Codex_pydantic_smart_union_generator + Codex_ryu_power_table | oracle 字节 | pydantic truncation modelled, not core-verified |
| record codecs (generated) | codex-rs/app-server-protocol/src/lib.rs | Codex_record_codecs | oracle 字节 | none known |
| serde_json float rendering (Ryu) | Cargo.lock ryu 1.0.22 via serde_json 1.0.157 | Codex_ryu_table_cover_trainer + Codex_ryu_power_table + Codex_ryu_split_literals | oracle 字节 | literal table vs generated audit registered |
| serde_json error positions | Cargo.lock serde_json 1.0.157 | Codex_ryu_power_table | oracle 字节 | error column model not core-verified |
| IDNA UTS46 + bidi + CONTEXTJ | Cargo.lock idna_adapter 1.2.1 / icu_normalizer 2.2.0 | Codex_idna_mapping_table + Codex_idna_bidi_contextj + Codex_unicode_joining_tables | oracle 字节 | mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived; pinned icu may be newer |
| emoji data + RGI sequences | unicode emoji-data (UTS #51) | Codex_unicode_emoji_tables | oracle 字节 | table Unicode 17.0 |
| redact word-boundary tables | Cargo.lock regex 1.12.3 unicode word class | Codex_unicode_emoji_tables | oracle 字节 | table Unicode 17.0 |
| ECMA pattern semantics | codex-rs/protocol (pattern fields) | Codex_pattern_ecma | oracle 字节 | none known |
| path URI / absolute path types | codex-rs/protocol/src/protocol.rs (AbsolutePathBuf) | Codex_path_uri | oracle 字节 | none known |
| shell environment + sanitized git url | codex-rs/protocol/src/shell_environment.rs + sanitized_git_url.rs | Codex_protocol_auxiliary_types | oracle 字节 | none known |
| num format + budget units | codex-rs/protocol/src/num_format.rs + budget_units.rs | Codex_precomputed_export_pydantic_plans | oracle 字节 | none known |
| crate goldens (registered tests) | codex-rs/protocol + history + rollout + state test suites | Codex_crate_goldens_registry + Codex_goldens_runner_sdk_samples | golden 文件 | execution deferred by hard rule |
| SDK sample runner | sdk/python + sdk/typescript samples | Codex_goldens_runner_sdk_samples | 状态对比 | network/login gates; spawn injected |
| COVER dictionary training | zstd dictBuilder (COVER/fastCover) | Codex_ryu_table_cover_trainer + Codex_cover_suffix_zstd_encoder | oracle 字节 | trainer byte-identity not claimed; tie-break contract in r17 optimal module |
| zstd entropy table selection | libzstd FSE/HUF selection | Codex_zstd_optimal_parser + Codex_zstd_frame_codec | oracle 字节 | cost model modelled; repeat mode added r17 |
| zstd optimal parser (btopt/btultra) | libzstd optimal parsing | Codex_zstd_optimal_parser | oracle 字节 | candidate order + price refresh modelled |
| generated-code formatting (prettier/ruff) | sdk + schema generation pipeline | Codex_internal_schema_sdk_dump_semantics | golden 文件 | formatter versions on oracle machine |
| sqlite quick-check + interrupt | codex-rs/state/src/sqlite.rs | Codex_internal_schema_sdk_dump_semantics | 状态对比 | none known |
| macOS ACL / Windows guard predicates | codex-rs/protocol/src/permissions/ | Codex_internal_schema_sdk_dump_semantics + Codex_permissions_enforcement | 状态对比 | platform guards modelled on Linux |
| sandbox projection input contract | codex-rs/protocol/src/permissions.rs | Codex_internal_schema_sdk_dump_semantics | 状态对比 | bwrap/seatbelt rendering is sandbox track's |
| experimental API surface | codex-rs/app-server-protocol (experimental exports) | Codex_experimental_api_registry | golden 文件 | none known |
| archive codec | codex-rs/rollout + state archive paths | Codex_archive_codec | oracle 字节 | none known |
| ids (thread/session/response-item) | codex-rs/protocol/src/thread_id.rs + session_id.rs + response_item_id.rs | Codex_ids | oracle 字节 | none known |
| realtime + request user input/permissions | codex-rs/protocol/src/realtime.rs + request_user_input.rs + request_permissions.rs | Codex_protocol_types + Codex_protocol_auxiliary_types | mock SSE | none known |
| guardian transcript + review format | codex-rs/protocol/src/guardian_transcript.rs + review_format.rs | Codex_precomputed_export_pydantic_plans | oracle 字节 | none known |
| memory citation + version | codex-rs/protocol/src/memory_citation.rs + memory_version.rs | Codex_protocol_auxiliary_types | oracle 字节 | none known |
| dynamic tools + plan tool + tool name | codex-rs/protocol/src/dynamic_tools.rs + plan_tool.rs + tool_name.rs | Codex_protocol_auxiliary_types | mock SSE | none known |
| agent path / environment / capabilities | codex-rs/protocol/src/agent_path.rs + environment.rs + capabilities.rs | Codex_regexp_pydantic_interpreter | 状态对比 | none known |

Remaining long tail (honest list):
- Actual execution of goldens/precomputed/SDK/scan
  registry against fixtures, oracle and spawn still
  deferred (hard rule); bodies + accounting transcribed,
  oracle/spawn injected, scan verdicts all not-run.
- IDNA table version delta: bidi/Mc 15.0.0 derived,
  mapping/NFC/joining 15.1.0, pinned idna_adapter 1.2.1 /
  icu_normalizer 2.2.0 possibly newer.
- Ryu literals derived by exact arithmetic under round
  16 normalization; audit vs crate constants registered
  in scan list, not executed. serde error columns +
  pydantic truncation modelled, not core-verified.
- COVER trainer / zstd encoder byte-identity with
  libzstd still not claimed (optimal DP + cost selection
  now transcribed; candidate order/price cadence
  modelled).
- ts_number retype transform not applied to
  Codex_generated_schema (integrator-owned);
  bwrap/seatbelt rendering stays sandbox track's.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 18 (T2 protocol): state/utils goldens 登记 + utils live 本体 + 扫描清单扩充

New modules codex_state_crate_goldens (562 lines) +
codex_output_truncation_utils (1,028) +
codex_utils_crate_goldens (390) +
codex_scan_registry_state_utils (197) = 2,177 new lines,
dune module list +4; each new file <= 2,000 lines
(reviewed). `dune build -j 2 --build-dir
~/.cache/occx-protocol-r18/build occx/lib/protocol` OK
incl. selfcheck executable (compile sanity only; hard
rule until 2026-12-24 07:36 CST, no network/login/
dialogue testing, no debugging, no compare/golden
execution; TMPDIR/build-dir under ~/.cache). Only
occx/lib/protocol/ touched by this track; no
commit/push. STUB markers in new modules: 0.
照抄登记 (copy 1:1 first, masking later; values in code
only, not in reports): upstream/dependency embedded
constants, error-message wording, env-var names, and
parameter tables in these modules are transcribed
verbatim (categories only).

Task areas cleared (逐 round-17 长尾登记项 + 登记缺口):
- [x] crate goldens 语义补登记 state: rounds 14/16
  registered 1,036 tests over protocol/history/rollout/
  app-server-protocol but never the state crate this
  track owns. All 267 state tests (36 files, 231 tokio,
  0 ignore, 0 should_panic) now registered name by name
  with per-file async subsets, requirement classification
  (pure / sqlite temp-home / platform predicate),
  migration-dir census (84 SQL), env contract, shard
  plan, runner adapter over round-16 libtest body.
- [x] crate goldens 语义补登记 utils 相邻 crate:
  utils/path-uri 98 + absolute-path 35 +
  output-truncation 25 + string 24 + secrets 12 +
  model-facing-id 10 + json-equality 6 = 210 tests
  (18 files, 0 tokio, 1 ignore) registered name by name;
  combined protocol-track registry now 1,513 tests with
  combined runner body (injected oracle, not executed).
- [x] live 执行本体语义 utils: utils/string
  (char-boundary floor/ceil, approx tokens 4B/token,
  TextTruncation plan/apply, truncate_middle_with_marker/
  with_token_budget, sanitize_metric_tag_value, find_uuids
  leftmost scanner, markdown hash-location suffix,
  serialized_json_bytes, to_ascii_json_string surrogate
  escaping, to_json_string_bounded wording),
  protocol TruncationPolicy (budgets, Mul ceil, config
  conversion), utils/output-truncation (ErrorContextBudget
  256/512, 1.2 serialization allowance, formatted warning
  header + lines count, truncate_mcp_tool_result preview/
  link-budget/auth-challenge strip, function-output payload
  + mixed/measured item truncation with omission notices,
  OutputBoundary normalize/rendered-offset remapping),
  utils/json-equality equivalent (key-order/formatting
  insensitive, sign-of-zero, repeated-key ambiguity
  decline, decimal_parts exact numbers, depth 64).
- [x] differential 扫描清单扩充: +28 surfaces in
  codex_scan_registry_state_utils (72 total with r17),
  mirrored in the table below; verdicts all not-run.
  Registration only -- no comparison executed.

Reuse (iron rule): truncate_middle_chars/utf8_decode_at
from Codex_protocol_error_state_decisions (r5), JSON value/printer
from Codex_json (ococ lib/json.ml shape), FCO items from
Codex_models, CallToolResult/plain_output_text from
Codex_event_payloads, TruncationPolicyConfig from
Codex_openai_models, runner/verdict/scan shapes from
rounds 14/16/17. ococ has no output-truncation/
json-equality/state-goldens code with codex semantics;
no dune dependency on the ococ library. Module headers
note sources. Width note: saturating arithmetic caps at
OCaml max_int (63-bit) vs Rust usize (64-bit), same shape.

### Differential 差异面扫描清单 (round 18 新增 28 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| state crate goldens (267 tests) | codex-rs/state/src/ (36 test files) | Codex_state_crate_goldens + Codex_state_db | 状态对比 | sqlite version; 231 tokio bodies |
| state migrations goldens | codex-rs/state/src/migrations_tests.rs + 84 SQL | Codex_state_migrations | 状态对比 | execution_time stamp modelled |
| state memories/goals/logs runtime | codex-rs/state/src/runtime/{memories,goals,logs}.rs | Codex_state_db | 状态对比 | none known |
| state thread sections/projects/read state | codex-rs/state/src/runtime/ | Codex_state_db | 状态对比 | none known |
| utils/path-uri goldens (98) | codex-rs/utils/path-uri/src/ | Codex_path_uri | oracle 字节 | IDNA host rewriting modelled |
| utils/absolute-path goldens (35) | codex-rs/utils/absolute-path/src/ | Codex_path_uri + codex_permissions_enforcement | oracle 字节 | 1 ignored upstream |
| utils/output-truncation live body | codex-rs/utils/output-truncation/src/lib.rs | Codex_output_truncation_utils | oracle 字节 | none known |
| utils/string truncation + approx tokens | codex-rs/utils/string/src/truncate.rs | codex_output_truncation_utils + semantics | oracle 字节 | none known |
| utils/string json helpers | codex-rs/utils/string/src/json.rs | Codex_output_truncation_utils | oracle 字节 | none known |
| utils/string metric tag/uuid/markdown suffix | codex-rs/utils/string/src/lib.rs | Codex_output_truncation_utils | oracle 字节 | regex_lite scanner modelled |
| utils/json-equality equivalent | codex-rs/utils/json-equality/src/lib.rs | Codex_output_truncation_utils | oracle 字节 | depth-64/repeated-key decline |
| utils/model-facing-id goldens (10) | codex-rs/utils/model-facing-id/ | Codex_event_payloads + Codex_history | oracle 字节 | none known |
| secrets sanitizer/local goldens (12) | codex-rs/secrets/src/ | Codex_protocol_error_state_decisions | oracle 字节 | redact table Unicode 17.0 |
| truncation policy budgets | protocol.rs TruncationPolicy | Codex_output_truncation_utils | oracle 字节 | none known |
| mcp tool result truncation | output-truncation truncate_mcp_tool_result | Codex_output_truncation_utils | mock SSE | none known |
| error context budget | output-truncation ErrorContextBudget | Codex_output_truncation_utils | oracle 字节 | none known |
| combined protocol-track goldens (1,513) | protocol+history+rollout+app-server-protocol+state+utils | codex_utils_crate_goldens + codex_goldens_runner_sdk_samples | golden 文件 | execution deferred (hard rule) |
| rollout recorder writer lock + ordinal | codex-rs/rollout/src/{recorder,writer_lock,ordinal}.rs | Codex_rollout_filesystem | 状态对比 | none known |
| rollout reverse scanner + seekable reader | codex-rs/rollout/src/{reverse_jsonl_scanner,seekable_reader}.rs | Codex_rollout_filesystem | oracle 字节 | none known |
| history guardian checkpoint envelope | codex-rs/history/src/guardian_history.rs | Codex_history + Codex_rollout_typed_payloads | golden 文件 | none known |
| protocol parse_command + shell environment | codex-rs/protocol/src/{parse_command,shell_environment}.rs | Codex_approvals + Codex_protocol_auxiliary_types | oracle 字节 | none known |
| protocol network policy + request country | codex-rs/protocol/src/{network_policy,request_country}.rs | Codex_protocol_types | oracle 字节 | none known |
| protocol hooks + guardian transcript | codex-rs/protocol/src/{hooks,guardian_transcript}.rs | Codex_event_payloads + longtail | oracle 字节 | none known |
| app-server experimental derive | codex-rs/app-server-protocol (experimental_api) | Codex_experimental_api_registry | golden 文件 | none known |
| generated python SDK model_dump | sdk/python (pydantic) | codex_internal_schema_sdk_dump_semantics + generated_python | oracle 字节 | pydantic version |
| zstd dictionary finalize + shrink | zstd dictBuilder COVER | codex_ryu_table_cover_trainer + codex_cover_suffix_zstd_encoder | oracle 字节 | trainer byte-identity not claimed |
| idna domain_to_ascii checked | idna_adapter 1.2.1 / icu 2.2.0 | codex_idna_bidi_contextj + codex_unicode_joining_tables | oracle 字节 | bidi/Mc 15.0.0-derived |
| serde strict derive edges | serde derive | semantics + rollout_typed | oracle 字节 | error columns modelled |

Remaining long tail (honest list):
- Actual execution of the now-1,513 registered tests,
  goldens/precomputed/SDK/scan registry (72 surfaces)
  against fixtures, oracle and spawn still deferred
  (hard rule); bodies + accounting transcribed, oracle/
  spawn injected, verdicts all not-run.
- IDNA table version delta: bidi/Mc 15.0.0 derived,
  mapping/NFC/joining 15.1.0, pinned idna_adapter 1.2.1 /
  icu_normalizer 2.2.0 possibly newer.
- Ryu literals audit vs crate constants, serde error
  columns, pydantic truncation: modelled/registered,
  not core-verified.
- COVER trainer / zstd encoder byte-identity with
  libzstd still not claimed (candidate order/price
  cadence modelled).
- ts_number retype transform not applied to
  Codex_generated_schema (integrator-owned);
  bwrap/seatbelt rendering stays sandbox track's.
- Saturating-arithmetic width: OCaml 63-bit cap vs Rust
  64-bit usize in r18 utils live (shape identical).
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 19 (T2 protocol): turn-metadata extractors 本体 + thread_data/realtime/mappers/serde_helpers + 扫描清单扩充

New modules codex_turn_metadata_records (1,341
lines) + codex_turn_metadata_extractors_mcp (1,681) +
codex_thread_data_realtime_mappers (744) +
codex_scan_registry_turn_metadata (79) = 3,845 new
lines, dune module list +4; each new file <= 2,000
lines (reviewed). No build this round per task
instruction (also no commit/push/relay; hard rule
until 2026-12-24 07:36 CST: no network/login/
dialogue testing, no debugging, no compare/golden
execution). Only occx/lib/protocol/ touched by this
track. STUB markers in new modules: 0.
照抄登记 (copy 1:1 first, masking later; values in
code only, not in reports): upstream/dependency
embedded constants, connector ids, meta keys,
error-message wording, env-var names, and parameter
tables in these modules are transcribed verbatim
(categories only).

Task areas cleared (逐 round-18 长尾登记项 + 登记
缺口: filename census showed protocol/history/
rollout/state sources all named in earlier rounds,
but five app-server-protocol files never named --
mappers, serde_helpers, v2/realtime_history,
v2/thread_data, turn_metadata_extractors/tool_cards
-- and the whole turn_metadata_extractors directory
had generated types only, no live bodies):
- [x] turn-metadata record/card types + wire shapes
  (turn_metadata.rs): typed variants with
  skip_serializing_none/default/double-option/
  unwrap_or_skip/DefaultOnError field-presence rules,
  metadata list limit default/cap contract, entry
  shape.
- [x] non-MCP extractors: mod dispatch (empty-id
  decline, FORMAT tag), activity (reasoning summary,
  command skill-path gate with upstream iterator-
  consumption shape, commentary directive/citation
  gates, sleep), agents (lifecycle/collaboration/
  participant ordering, assignment preview 256
  UTF-16 bound + deferred flag), attachments
  (summary vs steer, audio decline, inline-image
  rollout-token/data: gate, client-id take-once),
  file_edits (patch envelope budget arithmetic,
  rename attribution finish with ambiguity decline),
  images (file vs inline, panorama probe), web
  search (action shapes, text_result links).
- [x] MCP/native/pages/tool-card extractors: receipt
  proxy unwrap + error detection, display/
  requires-full-item gates, declared + legacy
  (notion/figma) resources, provider credits caps/
  icon filter, native dynamic cards (environment
  review/setup, created task, automation view/
  delete), pages connector routing + operation-
  results title attribution, drive/site/site-
  schedule cards (envelope choice, RFC3339 checks,
  schedule-suggestion UTF-16 bounds), browser/
  computer-use card (toolSurface decode, history
  gate, webMCP validation).
- [x] thread_data/realtime/mappers/serde_helpers:
  SessionSource core<->v2 conversions (mcp<->
  appServer, internal->unknown, serde(other)),
  ThreadSource string passthrough, history-mode,
  Thread compatibility decoder defaults
  (projectId version-skew shim), Turn/TurnError
  (additionalDetails always None), misalignment
  redacted Debug, realtime list params/response +
  query/coverage contract, v1 exec-one-off -> v2
  command/exec mapper (timeout overflow default),
  empty-path/double-option/nullable-schema helpers.
- [x] differential 扫描清单扩充: +26 surfaces in
  codex_scan_registry_turn_metadata (98 total with
  r17+r18), mirrored in the table below; verdicts
  all not-run. Registration only.

Reuse (iron rule): Codex_json (ococ lib/json.ml
shape), serialized_json_bytes from round-18 utils
live, core SessionSource/ThreadSource/history-mode
from Codex_protocol_types, misalignment types from
Codex_event_payloads, scan entry/verdict shapes from
rounds 17/18. ococ has no turn-metadata/thread-data
code with codex semantics; no dune dependency on the
ococ library. Module headers note sources. Modelled
deltas: Rust Unicode trim vs ASCII trim shape, url
crate parse/normalization (percent-encoding/IDNA),
chrono RFC3339 strictness, realtime projection read
path and metadata paging bodies stay app-server/
state tracks'.

### Differential 差异面扫描清单 (round 19 新增 26 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| turn metadata extract dispatch + FORMAT | turn_metadata_extractors/mod.rs | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata activity extractor | turn_metadata_extractors/activity.rs | codex_turn_metadata_records | golden 文件 | Unicode trim modelled |
| turn metadata agents + assignment preview | turn_metadata_extractors/agents.rs | codex_turn_metadata_records | golden 文件 | none known |
| turn metadata attachments/steer | turn_metadata_extractors/attachments.rs | codex_turn_metadata_records | golden 文件 | none known |
| turn metadata file edits budget + finish | turn_metadata_extractors/file_edits.rs | codex_turn_metadata_records | golden 文件 | none known |
| turn metadata generated image | turn_metadata_extractors/images.rs | codex_turn_metadata_records | golden 文件 | none known |
| turn metadata web search | turn_metadata_extractors/web_search.rs | codex_turn_metadata_records | golden 文件 | none known |
| turn metadata MCP collect + receipt unwrap | turn_metadata_extractors/mcp.rs | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata MCP display/requires-full-item | mcp.rs display | codex_turn_metadata_extractors_mcp | golden 文件 | url parse modelled |
| turn metadata MCP resources declared+legacy | mcp.rs resources | codex_turn_metadata_extractors_mcp | golden 文件 | url normalization modelled |
| turn metadata provider credits | mcp.rs provider_credits | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata native dynamic cards | turn_metadata_extractors/native.rs | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata pages cards | turn_metadata_extractors/pages.rs | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata drive card | tool_cards.rs drive | codex_turn_metadata_extractors_mcp | golden 文件 | url parse modelled |
| turn metadata site + site schedule cards | tool_cards.rs site* | codex_turn_metadata_extractors_mcp | golden 文件 | chrono RFC3339 modelled |
| turn metadata browser/computer-use card | tool_cards.rs browser | codex_turn_metadata_extractors_mcp | golden 文件 | none known |
| turn metadata record/card wire shapes | protocol/v2/turn_metadata.rs | codex_turn_metadata_records | oracle 字节 | none known |
| turn metadata list params/entry/page | turn_metadata.rs list types | codex_turn_metadata_records | golden 文件 | paging is app-server track's |
| extractor golden suites | turn_metadata_extractors/*_tests.rs | r19 modules | golden 文件 | execution deferred |
| thread_data source conversions | protocol/v2/thread_data.rs | codex_thread_data_realtime_mappers | oracle 字节 | none known |
| thread_data Thread compat decoder | thread_data.rs ThreadCompatibility | codex_thread_data_realtime_mappers | oracle 字节 | turns decode delegated |
| thread_data Turn/TurnError + redaction | protocol/v2/thread_data.rs | codex_thread_data_realtime_mappers | oracle 字节 | none known |
| realtime history params/response | protocol/v2/realtime_history.rs | codex_thread_data_realtime_mappers | 状态对比 | projection is app-server/state tracks' |
| mappers v1->v2 command exec | protocol/mappers.rs | codex_thread_data_realtime_mappers | oracle 字节 | none known |
| serde helpers | protocol/serde_helpers.rs | codex_thread_data_realtime_mappers | oracle 字节 | none known |
| rollout image reference token gate | rollout/src/lib.rs | codex_turn_metadata_records | oracle 字节 | none known |

Remaining long tail (honest list):
- Actual execution of the 1,513 registered tests,
  extractor golden suites, goldens/precomputed/SDK/
  scan registry (98 surfaces) against fixtures,
  oracle and spawn still deferred (hard rule);
  bodies + accounting transcribed, verdicts not-run.
- No compile check this round (task instruction:
  no build); syntax reviewed manually only.
- IDNA table version delta: bidi/Mc 15.0.0 derived,
  mapping/NFC/joining 15.1.0, pinned idna_adapter
  1.2.1 / icu_normalizer 2.2.0 possibly newer.
- Ryu literals audit vs crate constants, serde error
  columns, pydantic truncation: modelled/registered,
  not core-verified.
- COVER trainer / zstd encoder byte-identity with
  libzstd still not claimed (candidate order/price
  cadence modelled).
- ts_number retype transform not applied to
  Codex_generated_schema (integrator-owned);
  bwrap/seatbelt rendering stays sandbox track's;
  realtime projection + metadata paging bodies stay
  app-server/state tracks'.
- Saturating-arithmetic width: OCaml 63-bit cap vs
  Rust 64-bit usize in r18 utils live (shape same);
  Unicode trim/url/chrono modelled deltas above.
None verified beyond manual review (hard rule until
2026-12-24 07:36 CST; no build per task instruction).

## Round 20 (T2 protocol): auth/account 谓词 + legacy_events 本体 + rollout policy + heartbeat/checkpoint + 扫描清单扩充

New modules codex_auth_account_plan_types (475 lines) +
codex_legacy_event_conversion (970) +
codex_rollout_persistence_policy (434) +
codex_history_heartbeat_checkpoint (270) +
codex_scan_registry_auth_rollout (181) = 2,330 new lines,
dune module list +5; each new file <= 2,000 lines
(reviewed, max 970). `dune build -j 2 --build-dir
~/.cache/occx-protocol-r20/build occx/lib/protocol` OK
(compile sanity only; hard rule until 2026-12-24 07:36
CST, no network/login/dialogue testing, no debugging,
no compare/golden execution; TMPDIR/build-dir under
~/.cache). Only occx/lib/protocol/ touched by this
track; no commit/push. STUB markers in new modules: 0.
照抄登记 (copy 1:1 first, masking later; values in code
only, not in reports): upstream embedded constants,
plan/mode wire names, display names, truncation
markers/budgets, envelope wording, and parameter tables
in these modules are transcribed verbatim (categories
only).

Gap census this round: filename census again showed
protocol/history/rollout/state/app-server-protocol
sources all named in earlier rounds, so census moved to
pub-fn level -- 643 upstream pub fns in those crates are
unnamed in this track's modules (many covered under
other names); round 20 clears four coherent clusters
whose bodies were genuinely absent:
- [x] auth.rs + account.rs live bodies: AuthMode wire/
  Display + has_chatgpt_account/uses_codex_backend,
  KnownPlan raw/display/workspace, PlanType
  from_raw_value (ASCII-lowercase + aliases, unknown
  keeps original) vs serde untagged decode
  (case-sensitive), account PlanType (serde other, no
  aliases, default free) + family predicates
  (native-USD/thread-usage/team/business/education/
  workspace), KnownPlan/AuthPlanType conversions,
  ProviderAccount, RefreshTokenFailedError display.
- [x] legacy_events.rs HasLegacyEvent bodies over wire
  JSON: user-message flatten (message/text_elements
  rebasing with placeholder fallback, image/file/local/
  audio order + trailing-detail trim), agent message
  parts vs moderation single-event, reasoning raw gate,
  command/dynamic/collab begin/end (private-tool
  silence, receiver declines, not_found status,
  ReasoningEffort default medium), file-change/MCP
  declines (result wins, duration required, null
  arguments omitted), TurnItem/item-started/
  item-completed/EventMsg dispatch.
- [x] rollout policy.rs: persisted_rollout_item(s)/
  into_*, should_persist_response_item(_for_memories),
  persisted_event_msg three-set membership (durable/
  legacy-only/transient, guardian + sub-agent gates,
  MCP auth-challenge strip), item-completed legacy
  keep set vs paginated command/MCP truncation,
  truncate_mcp_tool_call (256KiB arguments projection,
  ambiguous-account selector/connector-drop, 64KiB
  result/error), has_ambiguous_account.
- [x] history heartbeat.rs + compaction_checkpoint.rs:
  UserInputOrigin (trigger + exact-single-kind metadata
  gate), Heartbeat envelope parse (3600-byte size gate
  with per-line reserve, id/timestamp charset+length
  bounds, whitespace preservation), checkpoint
  latest/from_item/is_usable/is_compatible_with
  (malformed newest stays visible).
- [x] differential 扫描清单扩充: +28 surfaces in
  codex_scan_registry_auth_rollout (126 total with
  r17+r18+r19), mirrored below; verdicts all not-run,
  each entry names concrete drive input + expected
  surface. Registration only.

Reuse (iron rule): Codex_json (ococ lib/json.ml shape),
round-18 truncate_middle_with_marker/serialized_json_
bytes/truncate_mcp_tool_result/auth-challenge strip,
Codex_event_payloads call_tool_result shape, scan
entry/verdict shapes from rounds 17-19. ococ has no
auth-plan/legacy-fanout/rollout-policy/heartbeat code
with codex semantics; no dune dependency on the ococ
library. Module headers note sources. Modelled deltas:
Duration wire rendering ("0s" default), ExtensionItem
sleep shape in legacy keep set, Rust Unicode trim vs
ASCII trim in has_ambiguous_account, JSON-level (not
typed-record) item/event representation.

### Differential 差异面扫描清单 (round 20 新增 28 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| auth mode wire + backend predicates | protocol/src/auth.rs AuthMode | codex_auth_account_plan_types | oracle 字节 | none known |
| auth plan from_raw_value aliases/case | auth.rs PlanType::from_raw_value | codex_auth_account_plan_types | oracle 字节 | none known |
| auth plan serde untagged case sensitivity | auth.rs PlanType/KnownPlan | codex_auth_account_plan_types | oracle 字节 | none known |
| known plan display names | auth.rs display_name | codex_auth_account_plan_types | oracle 字节 | none known |
| account plan family predicates | protocol/src/account.rs | codex_auth_account_plan_types | oracle 字节 | none known |
| account plan serde other, no aliases | account.rs PlanType | codex_auth_account_plan_types | oracle 字节 | none known |
| auth-to-account plan conversion | account.rs From impls | codex_auth_account_plan_types | oracle 字节 | none known |
| refresh token failed display | auth.rs RefreshTokenFailedError | codex_auth_account_plan_types | oracle 字节 | none known |
| legacy user message flatten/rebasing | legacy_events.rs + items.rs | codex_legacy_event_conversion | golden 文件 | none known |
| legacy agent message vs moderation | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | none known |
| legacy reasoning raw gate | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | none known |
| legacy command begin/end declines | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | duration wire modelled |
| legacy dynamic tool request/response | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | duration wire modelled |
| legacy collab begin/end matrix | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | none known |
| legacy file-change/MCP declines | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | none known |
| legacy TurnItem/lifecycle dispatch | legacy_events.rs HasLegacyEvent | codex_legacy_event_conversion | golden 文件 | none known |
| legacy web/image/review items | legacy_events.rs | codex_legacy_event_conversion | golden 文件 | none known |
| rollout policy response-item gates | rollout/src/policy.rs | codex_rollout_persistence_policy | oracle 字节 | none known |
| rollout policy event three sets | policy.rs persisted_event_msg | codex_rollout_persistence_policy | 状态对比 | none known |
| rollout policy legacy keep set | policy.rs item-completed | codex_rollout_persistence_policy | 状态对比 | sleep shape modelled |
| rollout policy command truncation | policy.rs | codex_rollout_persistence_policy | oracle 字节 | none known |
| rollout policy MCP arguments projection | policy.rs truncate_mcp_tool_call | codex_rollout_persistence_policy | oracle 字节 | none known |
| rollout policy MCP result/error truncation | policy.rs | codex_rollout_persistence_policy | oracle 字节 | none known |
| rollout policy envelope filter | policy.rs persisted_rollout_item | codex_rollout_persistence_policy | 状态对比 | none known |
| history heartbeat origin | history/src/heartbeat.rs | codex_history_heartbeat_checkpoint | oracle 字节 | none known |
| history heartbeat envelope bounds | heartbeat.rs parse | codex_history_heartbeat_checkpoint | oracle 字节 | none known |
| history compaction checkpoint | history/src/compaction_checkpoint.rs | codex_history_heartbeat_checkpoint | 状态对比 | none known |
| round20 golden suites | auth/account/policy/heartbeat tests | r20 modules | golden 文件 | execution deferred |

Remaining long tail (honest list):
- Actual execution of the 1,513 registered tests,
  extractor/round-20 golden suites, goldens/
  precomputed/SDK/scan registry (126 surfaces) against
  fixtures, oracle and spawn still deferred (hard
  rule); bodies + accounting transcribed, verdicts
  not-run.
- Pub-fn census remainder: ~600 upstream pub fns in
  protocol/history/rollout/state/app-server-protocol
  still unnamed in this track (incl. protocol error.rs
  helpers, permissions materialize_*, history retained-
  context method cluster, rollout list/image-fields,
  state sqlite/telemetry, app-server item_builders/
  event_mapping/live_thread_projection/thread_history);
  many are covered under other names -- next rounds
  should audit cluster by cluster like this one.
- IDNA table version delta: bidi/Mc 15.0.0 derived,
  mapping/NFC/joining 15.1.0, pinned idna_adapter 1.2.1 /
  icu_normalizer 2.2.0 possibly newer.
- Ryu literals audit vs crate constants, serde error
  columns, pydantic truncation: modelled/registered,
  not core-verified.
- COVER trainer / zstd encoder byte-identity with
  libzstd still not claimed (candidate order/price
  cadence modelled).
- ts_number retype transform not applied to
  Codex_generated_schema (integrator-owned);
  bwrap/seatbelt rendering stays sandbox track's;
  realtime projection + metadata paging bodies stay
  app-server/state tracks'.
- Saturating-arithmetic width (63-bit vs 64-bit),
  Unicode trim/url/chrono, Duration wire, sleep-item
  shape: modelled deltas noted per round.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Round 21 (2026-12-23, T2 protocol)

Pub-fn census remainder audit, cluster by cluster.
Headline finding: most of the ~600 "unnamed" pub fns
were already transcribed under other names (error.rs
in Codex_protocol_error_state_decisions, retained-context in
Codex_history, rollout image fields in
Codex_rollout_filesystem/Codex_state_db, permissions
materialize in Codex_protocol_auxiliary_types). Round 21
transcribes the genuinely missing bodies and records
the census mapping in codex_pubfn_census_audit.

- [x] item_builders.rs (471 lines): presentation
  (redact + shlex_join), review_output_text, file-
  change/command-execution builders, command_actions
  path-uri projection, guardian item synthesis +
  review notification, convert_patch_changes,
  FileUpdateChange display_paths/label/diff_body.
- [x] event_mapping.rs (761) + ThreadItemPayload::
  from(TurnItem) + CollabAgentState::from +
  ThreadItem/Notification timestamp rules: every
  item_event_to_server_notification arm incl.
  unreachable tail (exception modelled).
- [x] rollout list.rs (1,728) pure core: Cursor/
  AnchorState/parse_cursor, filesystem cursor,
  ProviderMatcher/SummaryFilters/matches_cwd_filters,
  read_head_summary/event_msg_preview/build gate/
  head projection, session-meta head errors,
  traverse pagination/scan-cap/next-cursor, find_*
  decision flow + filename selection, rollout_date_
  parts. FS/DB/search effects injected.
- [x] live_thread_projection.rs (455) +
  thread_history_projection.rs (108) +
  turn_items_view.rs (93) + mappers.rs (24):
  observe/retention/eviction/output cap, per-line
  change sets, summary projection/delivered-prompt
  detection, exec one-off params conversion.
- [x] census deltas: error.rs compatibility
  constructors/Debug/downcast/kind, MessageRetention
  ::saved + RetainedInputSource::from + source()
  identity, rollout_image_dimensions + externalize/
  hydrate decision cores, materialize_project_roots_
  with_path_uris glob + home-relative deny guard.
- [x] differential 扫描清单扩充: +33 surfaces in
  codex_scan_registry_item_projection (159 total with
  r17-r20), mirrored below; verdicts all not-run.

Reuse (iron rule): Codex_json (ococ lib/json.ml
shape), semantics redact_secrets + error types,
event_payloads review/duration/guardian shapes,
approvals parsed/file-change JSON, rollout filename
+ history-mode guard, rollout_fs image slots,
state_db guardian/preview helpers, history retained
types. No dune dependency on the ococ library.
Modelled deltas: PathUri/RegisteredPath lexical
join + environment URI rendering, shlex quoting,
execve parse_command classifier fallback, TurnItem
nested enum renames, utf8-lossy passthrough, cursor
offset normalization, POSIX path normalization,
ptr-identity source lookup, home-relative detection,
FS/DB/store effects injected.

### Differential 差异面扫描清单 (round 21 新增 33 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| command presentation redaction/shlex | item_builders.rs from_raw | codex_app_server_item_builders | oracle 字节 | shlex modelled |
| command actions path-uri | item_builders.rs | codex_app_server_item_builders | oracle 字节 | join modelled |
| file change builders/patch sort | item_builders.rs | codex_app_server_item_builders | golden 文件 | qualify modelled |
| command execution builders | item_builders.rs | codex_app_server_item_builders | golden 文件 | none known |
| guardian item declines | item_builders.rs | codex_app_server_item_builders | oracle 字节 | parse_command modelled |
| guardian review notification | item_builders.rs | codex_app_server_item_builders | oracle 字节 | none known |
| file change display paths | item_builders.rs | codex_app_server_item_builders | oracle 字节 | URI modelled |
| event mapping dynamic/collab | event_mapping.rs | codex_app_server_event_mapping | golden 文件 | none known |
| event mapping deltas | event_mapping.rs | codex_app_server_event_mapping | oracle 字节 | none known |
| event mapping item lifecycle | event_mapping.rs | codex_app_server_event_mapping | golden 文件 | renames modelled |
| event mapping exec/patch/mcp | event_mapping.rs | codex_app_server_event_mapping | oracle 字节 | utf8-lossy modelled |
| event mapping unreachable | event_mapping.rs | codex_app_server_event_mapping | oracle 字节 | exception modelled |
| TurnItem to ThreadItemPayload | v2/item.rs From | codex_app_server_event_mapping | golden 文件 | renames modelled |
| rollout list cursor | list.rs parse_cursor | codex_rollout_thread_list | oracle 字节 | offset modelled |
| rollout list anchor skip | list.rs AnchorState | codex_rollout_thread_list | 状态对比 | none known |
| rollout list filesystem cursor | list.rs | codex_rollout_thread_list | oracle 字节 | none known |
| rollout list filters | list.rs SummaryFilters | codex_rollout_thread_list | oracle 字节 | normalization modelled |
| rollout list head summary | list.rs read_head_summary | codex_rollout_thread_list | golden 文件 | none known |
| rollout list build gate/head | list.rs | codex_rollout_thread_list | golden 文件 | none known |
| rollout list session meta errors | list.rs read_session_meta_* | codex_rollout_thread_list | oracle 字节 | none known |
| rollout list traverse/cap | list.rs traverse_* | codex_rollout_thread_list | 状态对比 | fs injected |
| rollout list find decision | list.rs find_thread_path_* | codex_rollout_thread_list | 状态对比 | db/fs injected |
| rollout list filename selection | list.rs find_*/date_parts | codex_rollout_thread_list | oracle 字节 | none known |
| live projection observe | live_thread_projection.rs | codex_live_thread_projection | 状态对比 | none known |
| live projection retention | live_thread_projection.rs | codex_live_thread_projection | 状态对比 | none known |
| live projection output cap | live_thread_projection.rs | codex_live_thread_projection | oracle 字节 | none known |
| turn items view summary | turn_items_view.rs | codex_live_thread_projection | oracle 字节 | kind set modelled |
| thread history projection | thread_history_projection.rs | codex_live_thread_projection | golden 文件 | none known |
| mappers exec one-off | mappers.rs | codex_live_thread_projection | oracle 字节 | none known |
| error constructors/debug | error.rs | codex_pubfn_census_audit | oracle 字节 | debug modelled |
| retained saved/source | retained_context.rs | codex_pubfn_census_audit | 状态对比 | ptr modelled |
| image dimensions/plans | images.rs | codex_pubfn_census_audit | 状态对比 | store injected |
| materialize path-uris guard | permissions.rs | codex_pubfn_census_audit | oracle 字节 | home-relative modelled |

Remaining long tail (honest list, round 21):
- Actual execution of registered tests/goldens/scan
  registry (159 surfaces) still deferred (hard rule);
  verdicts not-run.
- Pub-fn census remainder after this audit: state
  sqlite/telemetry bodies, thread_history.rs builder
  (1,974 lines, app-server/state tracks), permissions
  target/enforcement/protected_targets submodules,
  protocol prompts/models subtrees -- still unnamed
  or partial in this track; error/retained/image/
  list/item-builder/event-mapping/live-projection
  clusters now named + mapped in r21 census tables.
- Modelled deltas above (PathUri, shlex, parse_
  command, renames, utf8-lossy, normalization) need
  oracle diffs once the hard rule lifts.
- IDNA/Ryu/COVER/zstd/ts_number/saturating-width
  deltas from earlier rounds unchanged.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Semantic rename + prompts/state/permissions long tail (T2 protocol, 2026-12-23; transcription only)

User hard rule: no serial/index filenames. All 43
codex_protocol_rNN[_suffix].ml files renamed via git mv to
semantic class names (module references, aliases,
scan_registry_* variables, dune modules and this file
updated in-directory; only semantic change is naming).
Also renamed vague names: codex_protocol_extra ->
codex_protocol_auxiliary_types, codex_protocol_longtail ->
codex_precomputed_export_pydantic_plans,
codex_protocol_semantics -> codex_protocol_error_state_decisions,
codex_schema_semantics -> codex_json_schema_validator_codecs,
codex_sdk_surface -> codex_sdk_samples_tests_registry,
codex_rollout_fs -> codex_rollout_filesystem,
codex_rollout_typed -> codex_rollout_typed_payloads,
codex_generated_artifact_semantics (interim) ->
codex_internal_schema_sdk_dump_semantics,
codex_precomputed_export_semantics (interim) ->
codex_precomputed_export_pydantic_plans,
codex_auth_account_semantics (interim) ->
codex_auth_account_plan_types,
codex_output_truncation_semantics (interim) ->
codex_output_truncation_utils, codex_pubfn_census_remainder
(interim) -> codex_pubfn_census_audit,
codex_export_goldens_number_semantics (interim) ->
codex_export_goldens_number_rendering,
codex_protocol_crate_surface (interim) ->
codex_protocol_auxiliary_types.
Cross-track note: occx/lib/codex_integration.ml referenced
Codex_protocol.Codex_schema_semantics; integrator must
rewire to Codex_json_schema_validator_codecs. No other
out-of-directory references to renamed protocol modules
were found by grep at rename time.
Standing scan entry (every round): filename-norm scan --
zero serial/index/round/part/tail/longtail/deep/misc/extra
filenames in occx/lib/protocol; semantic class names only.
Registered as first entry of
codex_scan_registry_prompts_state.

New modules (3,742 lines, each <= 2,000):
- codex_state_sqlite_telemetry (666): state/src/sqlite.rs
  SqliteConfig constructors/paths/RuntimeDbSpec table/
  validate_log_dir/journal policy/pool-open plans,
  telemetry.rs DbTelemetry/install-once/record_*/
  classify_error + lib.rs metric constants,
  sqlite/rollout_images.rs entry plans.
- codex_permissions_protected_targets (869):
  permissions/protected_targets.rs (Protection,
  protected_link_paths, metadata_link_paths,
  resolve_denied_path, SeatbeltEntries allows_grant,
  ambient fallback), target.rs executor-context ops
  (validate_context_paths, unreadable roots, approved
  entries, shadowed wording), path_access.rs matcher/
  metadata denial/allows_reopening, local_aliases/
  deny_read_validator/windows_glob types. FS probes injected.
- codex_executed_tool_calls_metadata (845):
  models/executed_tool_calls.rs metadata byte accounting,
  inventory/completeness, bound shedding order,
  ToolResultMetadata/Body/Sources/Truncation, ResponseItem
  mutators; models/mcp_content.rs McpToolOutput projection,
  is_json_fallback, convert_mcp_content_to_items.
- codex_prompts_model_messages (1,197): prompts crate
  resolution/rendering bodies + templates/** embedded
  verbatim (22 template files); guardian composition,
  realtime/review/update-plan rendering, description
  prefix budget, bounded guidance fallbacks.
- codex_scan_registry_prompts_state (165): 29 new scan
  entries (159 -> 188 registered surfaces), incl. the
  standing filename-norm entry. Registration only.

Reuse: Codex_state_db filenames/busy shapes,
Codex_permissions_enforcement writable-root shape,
Codex_protocol_types protected metadata names,
Codex_models executed-call shape/constants, Codex_json
value shape (ococ lib/json.ml), json equality from
Codex_output_truncation_utils. No dune dependency on
ocaml_opencode_lib. Copy-first: metric names, phase
labels, error wording, prompt templates verbatim.

Remaining long tail (honest list):
- Actual execution of registered tests/goldens/scan
  registry (188 surfaces) still deferred (hard rule);
  verdicts not-run.
- thread_history.rs builder (app-server/state tracks),
  prompts model_messages subfamily record bodies beyond
  resolution accessors (apps/collaboration/incremental/
  plugins field-level records), permissions_instructions
  full composition, state runtime worker bodies already
  registered earlier -- partial/named, not all live.
- Modelled deltas: FS-probe injection in protected
  targets, pool-open plans vs sqlx pools, guardian
  transcript-json constant owned by guardian-context
  track, template render placeholder spellings.
- IDNA/Ryu/COVER/zstd/ts_number deltas unchanged.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST): dune build -j 2
occx/lib/protocol/codex_protocol.cma OK.

## Message families + permissions composition (T2 protocol, 2026-12-23; transcription only)

Field-level bodies for the prompts/model_messages subfamilies
and the permissions_instructions composition that the previous
round left partial/named (flattened resolver + constants).
New modules (2,070 lines, each <= 2,000):

- codex_model_message_families (1,040): prompts/src/
  model_messages.rs tool-family selectors (history/notes/
  context-management/confirmation/send-message/mcp-resources/
  code-mode/indirect + functions-namespace prefixes,
  persistent turn budget), validate_description_prefix_budget
  over the four prefix maps, MultiAgentToolMessages::by_name
  (16 names); model_messages/apps.rs (800-byte bound, empty
  override), collaboration.rs + collaboration-mode-templates
  default/plan templates embedded verbatim, guardian.rs
  (auto-review record + classifier selection),
  incremental_tools.rs (11 fields, 512-byte bound, blank
  direct-namespace rejection), plugins.rs (generic/selected/
  recommendations, literal + single-placeholder template
  validation, marker/control rejection), multi_agent.rs
  (V2/V3 role defaults, mode/hint, for_roles V3 gating),
  permissions.rs (resolved approval + permission records,
  source identity, trim_end approved-prefixes). Unicode
  White_Space trim and Cc control helpers (UTF-8 codepoints).
- codex_permissions_instructions_composition (700):
  permissions_instructions.rs from_resolved (32KiB shared
  displayed-path budget, whole-entry omission, suppressed-
  roots refund, section order, trailing newline),
  sandbox_text, approval_text (catalog vs bundled, catalog
  prefixes alongside on-request approval, auto-review suffix,
  danger-full-access+enabled+never bundled special case),
  granular_instructions categories; approval_instructions.rs
  bounded headings (500 bytes, control/brace/separator/marker
  rejection, saved-prefix heading); path_warnings.rs denied-
  reads/omitted presentation bounds; writable_roots.rs
  singular/plural + override validation; protocol models.rs
  format_allow_prefixes (sort, 100 cap, 5000-char cut,
  truncation marker); fact preparation (sandbox-mode/network
  derivation, sort/dedup) and with/without approved-prefixes
  pair. FS-policy fact gathering injected as prepared facts.
- codex_multi_agent_role_instructions (169):
  multi_agent_instructions.rs composed body (update-plan
  omission, wait-agent, V2 direct-only, V2/V3 shared,
  concurrency guidance, model-override hint),
  concurrency_only, marker selection (already-marked
  configured body unmarked), context-fragments
  matches_marked_text/render.
- codex_scan_registry_message_families (161): 28 new scan
  entries (188 -> 216 registered surfaces), incl. the
  standing filename-norm entry. Registration only.

Reuse: Codex_openai_models catalog records,
Codex_prompts_model_messages templates/constants/resolved-
message identity/without_update_plan_instructions,
Codex_protocol_types multi-agent version, Codex_config_types
sandbox/reviewer/approval/granular/network shapes, Codex_json
string quoting (ococ lib/json.ml shape). No dune dependency
on ocaml_opencode_lib. Copy-first: all wording, templates,
markers, limits verbatim.

### Differential 差异面扫描清单 (本轮新增 28 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| filename-norm standing scan | occx/lib/protocol/*.ml | codex_scan_registry_message_families | golden 文件 | none known |
| apps usage bound | model_messages/apps.rs | codex_model_message_families | oracle 字节 | none known |
| collaboration resolution/templates | collaboration.rs + templates crate | codex_model_message_families | golden 文件 | none known |
| auto-review family | model_messages/guardian.rs | codex_model_message_families | oracle 字节 | none known |
| guardian classifier selection | model_messages/guardian.rs | codex_model_message_families | oracle 字节 | none known |
| incremental tools bounds | model_messages/incremental_tools.rs | codex_model_message_families | oracle 字节 | none known |
| plugin generic validation | model_messages/plugins.rs | codex_model_message_families | oracle 字节 | none known |
| plugin selected templates | model_messages/plugins.rs | codex_model_message_families | oracle 字节 | none known |
| plugin recommendations | model_messages/plugins.rs | codex_model_message_families | oracle 字节 | none known |
| multi-agent role/mode | model_messages/multi_agent.rs | codex_model_message_families | oracle 字节 | none known |
| multi-agent for-roles V3 gate | model_messages/multi_agent.rs | codex_model_message_families | 状态对比 | none known |
| approval family resolution | model_messages/permissions.rs | codex_model_message_families | oracle 字节 | none known |
| permission family resolution | model_messages/permissions.rs | codex_model_message_families | oracle 字节 | none known |
| tool family selectors | model_messages.rs | codex_model_message_families | 状态对比 | none known |
| multi-agent tool by-name | openai_models.rs by_name | codex_model_message_families | oracle 字节 | none known |
| prefix budget over maps | model_messages.rs validate | codex_model_message_families | oracle 字节 | unicode trim modelled |
| permissions path budget | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| suppressed roots refund | permissions_instructions.rs | codex_permissions_instructions_composition | 状态对比 | none known |
| sandbox section rendering | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | template parse modelled |
| approval section selection | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| full-access never special case | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| catalog prefixes alongside | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| granular categories | permissions_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| approved prefixes formatting | protocol models.rs | codex_permissions_instructions_composition | oracle 字节 | json quoting modelled |
| bounded heading validation | approval_instructions.rs | codex_permissions_instructions_composition | oracle 字节 | unicode control modelled |
| writable roots sentence | writable_roots.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| denied reads presentation | path_warnings.rs | codex_permissions_instructions_composition | oracle 字节 | none known |
| multi-agent composed body/markers | multi_agent_instructions.rs + fragment.rs | codex_multi_agent_role_instructions | golden 文件 | none known |

Remaining long tail (honest list):
- Actual execution of registered tests/goldens/scan
  registry (216 surfaces) still deferred (hard rule);
  verdicts not-run.
- thread_history.rs builder (1,974 lines, app-server/state
  tracks), state runtime worker bodies, permissions FS-policy
  fact gathering behind the injected facts (resolved entries,
  unreadable roots/globs per entry, exec-policy prefixes),
  guardian transcript-json constant owned by guardian-context
  track -- partial/named, not all live.
- Modelled deltas: Unicode trim/control vs Rust char
  semantics on invalid UTF-8, sandbox template parse/cache,
  JSON quoting escape spellings, FS/DB effects injected.
- IDNA/Ryu/COVER/zstd/ts_number deltas unchanged.
None verified beyond compile sanity (hard rule until
2026-12-24 07:36 CST).

## Policy queries + content projection + record stores (T2 protocol, 2026-12-23; transcription only)

Pub-fn census remainder clusters given bodies under their
upstream names. New modules (3,951 lines, each <= 2,000):

- codex_permissions_policy_queries (1,603): protocol/src/
  permissions.rs entry/policy query surface (legacy writable
  path, root-write grant, convention denied/full-disk forms,
  workspace-write template + metadata carveouts with FS probes
  injected, deny preservation, ReadDenyMatcher constructors/
  checks, local matchers, additional roots, readable/writable/
  unreadable roots+globs, expanded deny globs, legacy policy
  projection in cwd/remote/template forms, semantic signature/
  equivalence, direct-enforcement need, compatibility and
  remote-compatibility policies); models.rs SandboxPermissions
  predicates, ActivePermissionProfile constructors,
  PermissionProfile derivations (intersect-with-read-only,
  runtime/legacy-template/for-cwd construction, inherited/
  workspace-root flags, legacy label, template round-trip
  check, runtime pair); permission_profile_snapshot.rs
  legacy/active/session snapshots with profile roots.
- codex_response_item_content_projection (695): models.rs
  ResponseItem audio parts/references/file ids, encrypted
  clearing, item type/id/prefix, passthrough accessor pair,
  turn-id/create-time stamping, passthrough clearing with
  default collapse, media label/tag helpers, local image
  content items with placeholder arms (decoder injected),
  function-call-output payload helpers and Display form,
  CallToolResult both output modes, ResponseInputItem
  conversion.
- codex_state_runtime_record_stores (1,460): state/src/runtime/
  projects (cursor codec, list query, row folding, create/
  update/move/delete decisions), queued_items (change version,
  changes, enqueue cap, page/update/delete, reorder set check
  and order assignment), thread_attachments (identity/payload/
  page validation, copy/add/remove, owner+attachment cursors),
  thread_sections + thread_section_order (pinned guard,
  ordering page, move position midpoint/renumber arithmetic),
  thread_read_state (chunked read, initial revision, publish,
  CAS update), remote_control enrollment, rollout_migration
  frontier/skips, external_agent_config_imports records,
  guardian_feedback retention. Each method is its exact SQL
  with ordered binds plus decision arithmetic; transaction
  kind recorded; UUID/clock injected.
- codex_scan_registry_policy_records (193): 36 new scan
  entries (216 -> 252 registered surfaces), incl. the
  standing filename-norm entry. Registration only.

Reuse: Codex_models entry/policy/profile/response-item types,
Codex_protocol_auxiliary_types resolved-entry/glob/read-deny
engine, Codex_permissions_enforcement projection/dedup/
convention, Codex_config_types legacy SandboxPolicy,
Codex_executed_tool_calls_metadata MCP conversion,
Codex_state_db SQL literal encoding and queue cap, Codex_json
value shape (ococ lib/json.ml). No dune dependency on
ocaml_opencode_lib. Copy-first: SQL text, error wording,
labels, tags, limits and cursor formats verbatim (values in
code only).

### Differential 差异面扫描清单 (本轮新增 36 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| filename-norm standing scan | occx/lib/protocol/*.ml filenames | Codex_scan_registry_policy_records | golden 文件 | none known |
| sandbox permissions predicates | protocol/src/models.rs SandboxPermissions | Codex_permissions_policy_queries | oracle 字节 | none known |
| entry legacy writable path | protocol/src/permissions.rs legacy_writable_path | Codex_permissions_policy_queries | oracle 字节 | none known |
| grants root write entry form | protocol/src/permissions.rs grants_root_write | Codex_permissions_policy_queries | oracle 字节 | same-target modelled |
| denied restrictions convention | protocol/src/permissions.rs has_denied_read_restrictions_for_convention | Codex_permissions_policy_queries | oracle 字节 | none known |
| full disk write narrowing | protocol/src/permissions.rs has_write_narrowing_entries | Codex_permissions_policy_queries | oracle 字节 | none known |
| workspace write template | protocol/src/permissions.rs workspace_write_template | Codex_permissions_policy_queries | golden 文件 | none known |
| workspace write metadata carveouts | protocol/src/permissions.rs default_read_only_subpaths_for_writable_root | Codex_permissions_policy_queries | 状态对比 | fs probe injected |
| preserve deny restrictions | protocol/src/permissions.rs preserve_deny_read_restrictions_from | Codex_permissions_policy_queries | 状态对比 | none known |
| read deny matcher constructors | protocol/src/permissions.rs ReadDenyMatcher | Codex_permissions_policy_queries | oracle 字节 | glob modelled |
| local read write matchers | protocol/src/permissions.rs local_read_path_matcher/can_write_local_path_with_cwd | Codex_permissions_policy_queries | oracle 字节 | none known |
| additional roots widening | protocol/src/permissions.rs with_additional_readable/writable_roots | Codex_permissions_policy_queries | 状态对比 | none known |
| legacy policy projection | protocol/src/permissions.rs to_legacy_sandbox_policy_with_projection | Codex_permissions_policy_queries | oracle 字节 | none known |
| semantic equivalence signature | protocol/src/permissions.rs is_semantically_equivalent_to | Codex_permissions_policy_queries | 状态对比 | enforcement modelled |
| direct runtime enforcement need | protocol/src/permissions.rs needs_direct_runtime_enforcement | Codex_permissions_policy_queries | 状态对比 | fs probe injected |
| profile intersect read only | protocol/src/models.rs intersect_with_read_only | Codex_permissions_policy_queries | oracle 字节 | none known |
| profile legacy label template | protocol/src/models.rs legacy_sandbox_policy_label/to_legacy_sandbox_policy_template | Codex_permissions_policy_queries | oracle 字节 | none known |
| compatibility sandbox policy | protocol/src/permissions.rs compatibility/remote_compatibility | Codex_permissions_policy_queries | oracle 字节 | temp grants modelled |
| profile snapshot binding | protocol/src/permission_profile_snapshot.rs | Codex_permissions_policy_queries | 状态对比 | none known |
| response item audio projection | protocol/src/models.rs audio_parts/file_audio_ids | Codex_response_item_content_projection | oracle 字节 | none known |
| response item encrypted clearing | protocol/src/models.rs clear_encrypted_content | Codex_response_item_content_projection | oracle 字节 | none known |
| response item identity | protocol/src/models.rs item_type/id/set_id/id_prefix | Codex_response_item_content_projection | golden 文件 | none known |
| passthrough clearing collapse | protocol/src/models.rs clear_content_item_kinds/metadata | Codex_response_item_content_projection | 状态对比 | none known |
| create time stamping | protocol/src/models.rs set_create_time_if_missing | Codex_response_item_content_projection | 状态对比 | none known |
| media label tags | protocol/src/models.rs image/audio tag helpers | Codex_response_item_content_projection | oracle 字节 | none known |
| local image content items | protocol/src/models.rs local_image_content_items_with_label_number | Codex_response_item_content_projection | oracle 字节 | decoder injected |
| call tool result payload | protocol/src/models.rs CallToolResult::as_function_call_output_payload | Codex_response_item_content_projection | oracle 字节 | none known |
| project cursor and list query | state/src/runtime/projects.rs project_cursor/parse/list query | Codex_state_runtime_record_stores | oracle 字节 | none known |
| project mutation decisions | state/src/runtime/projects.rs create/update/move/delete | Codex_state_runtime_record_stores | 状态对比 | uuid/clock injected |
| queue reorder and caps | state/src/runtime/queued_items.rs | Codex_state_runtime_record_stores | 状态对比 | none known |
| attachment validation cursors | state/src/runtime/thread_attachments.rs | Codex_state_runtime_record_stores | oracle 字节 | none known |
| section ordering arithmetic | state/src/runtime/thread_section_order.rs | Codex_state_runtime_record_stores | 状态对比 | none known |
| read state publish cas | state/src/runtime/thread_read_state.rs | Codex_state_runtime_record_stores | 状态对比 | revision injected |
| remote enrollment upsert | state/src/runtime/remote_control.rs | Codex_state_runtime_record_stores | 状态对比 | none known |
| rollout migration frontier | state/src/runtime/rollout_migration.rs | Codex_state_runtime_record_stores | 状态对比 | none known |
| external import history records | state/src/runtime/external_agent_config_imports.rs | Codex_state_runtime_record_stores | golden 文件 | none known |
| guardian feedback retention | state/src/runtime/guardian_feedback.rs | Codex_state_runtime_record_stores | 状态对比 | none known |

Remaining long tail (honest list):
- Actual execution of registered tests/goldens/scan
  registry (252 surfaces) still deferred (hard rule);
  verdicts not-run.
- thread_history.rs builder (app-server/state tracks), state
  runtime worker bodies (threads/memories/logs/goals live
  execution behind the record-store plans), permissions
  FS-policy fact gathering behind injected probes, image
  decoding behind the injected loader -- partial/named.
- Modelled deltas: same-target path identity, glob matcher,
  enforcement projection, temp-grant resolution, UUID/clock
  injection in record stores, plan execution vs sqlx pools.
- IDNA/Ryu/COVER/zstd/ts_number deltas unchanged.
None verified beyond parse sanity (hard rule until
2026-12-24 07:36 CST); dune build left to the coordinator.

## Thread history builder + state runtime workers (T2 protocol, 2026-12-23; transcription only)

Census remainder from the round-24 honest list given bodies.
New modules (2,993 lines, each <= 2,000):

- codex_thread_history_builder (1,842):
  app-server-protocol/src/protocol/thread_history.rs in full --
  build_turns_from_rollout_items, ItemTimes legacy zero rules,
  turn metadata/change set/accumulator (first-change order,
  latest snapshot, rollback drops), builder snapshots/positions,
  collect_changes time republishing, every event handler
  (user/agent/reasoning, materialized lifecycle gating, web
  search, exec, guardian, patch, dynamic/MCP tool calls, image
  view/generation, collab spawn/interaction/wait/close/resume,
  sub-agent activity, compaction, review mode, error gate, turn
  aborted/started/complete matching, rollback renumbering),
  build_user_inputs with has_complete_image/audio_order,
  hook-prompt XML parsing, TurnItemIndex threshold/indexing,
  PendingTurn conversions. UUID/new-item-id injected.
- codex_state_runtime_workers (1,052): state/src/runtime/
  goals.rs (snapshot/deferral/replace/insert/four-arm update/
  pause/usage-limit/delete/four-mode accounting), logs.rs
  (insert batch, three partition prunes at 10MiB/1000 rows,
  query/max filters, feedback CTE + line format + byte cap),
  threads.rs (get, paginated promotion, preview, spawn graph,
  rollout path, insert-if-absent, upsert conflict arms, setters,
  touch/recency/token guards, timestamp allocation, git CASE,
  archive decisions, deletion-state, delete-strict ordering,
  page folding), memories.rs (usage, source-needs-update,
  startup claim scan bounds/cutoffs; claim/mark/selection live
  bodies remain Codex_state_db). Exact SQL + ordered binds +
  decision arithmetic in record-store plan shape.
- codex_scan_registry_thread_workers (99): 39 new scan
  entries (252 -> 291 registered surfaces), incl. the
  standing filename-norm entry. Registration only, not-run.

Reuse: item builders, event mapping payload/collab conversion,
live projection turn error, protocol-types error gate, event
payload review parsing, record-store plan rendering, state_db
status/memory constants and guardian title, Codex_json shape
(ococ lib/json.ml). No dune dependency on ocaml_opencode_lib.
Copy-first: SQL, caps, filters, spellings, fallback/warn
wording, id formats verbatim (values in code only). Parse
sanity only (ocamlc -dparsetree); dune build left to the
coordinator; no network/login/dialogue testing, no
differential execution (transcription before loop scanning).

### Differential 差异面扫描清单 (本轮新增 39 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| filename-norm standing scan | occx/lib/protocol/*.ml filenames | Codex_scan_registry_thread_workers | golden 文件 | none known |
| build turns from rollout items | app-server-protocol/src/protocol/thread_history.rs build_turns_from_rollout_items | Codex_thread_history_builder | golden 文件 | uuid injected |
| builder snapshots positions | thread_history.rs active_turn_*/turn_snapshot | Codex_thread_history_builder | 状态对比 | none known |
| change set accumulator | thread_history.rs ThreadHistoryChangeAccumulator | Codex_thread_history_builder | 状态对比 | none known |
| collect changes item times | thread_history.rs collect_changes | Codex_thread_history_builder | 状态对比 | none known |
| user message turn routing | thread_history.rs handle_user_message/build_user_inputs | Codex_thread_history_builder | golden 文件 | none known |
| agent message moderation id | thread_history.rs handle_agent_message | Codex_thread_history_builder | oracle 字节 | none known |
| reasoning append merging | thread_history.rs handle_agent_reasoning{,_raw_content} | Codex_thread_history_builder | 状态对比 | none known |
| materialized lifecycle gating | thread_history.rs handle_materialized_item_lifecycle | Codex_thread_history_builder | golden 文件 | none known |
| legacy item times idless | thread_history.rs record_item_times/has_idless_legacy_copy | Codex_thread_history_builder | 状态对比 | none known |
| web search begin end | thread_history.rs handle_web_search_{begin,end} | Codex_thread_history_builder | oracle 字节 | none known |
| exec command turn routing | thread_history.rs handle_exec_command_{begin,end} | Codex_thread_history_builder | 状态对比 | none known |
| guardian assessment status | thread_history.rs handle_guardian_assessment | Codex_thread_history_builder | oracle 字节 | none known |
| patch and approval routing | thread_history.rs patch/apply-patch handlers | Codex_thread_history_builder | 状态对比 | none known |
| dynamic tool call lifecycle | thread_history.rs dynamic tool handlers | Codex_thread_history_builder | oracle 字节 | none known |
| mcp tool call lifecycle | thread_history.rs mcp tool handlers | Codex_thread_history_builder | oracle 字节 | none known |
| image generation lifecycle | thread_history.rs image generation handlers | Codex_thread_history_builder | golden 文件 | none known |
| collab spawn interaction | thread_history.rs collab spawn/interaction | Codex_thread_history_builder | 状态对比 | none known |
| collab wait terminal guard | thread_history.rs handle_collab_waiting_end | Codex_thread_history_builder | 状态对比 | none known |
| collab close resume activity | thread_history.rs close/resume/sub-agent | Codex_thread_history_builder | oracle 字节 | none known |
| review mode upsert | thread_history.rs entered/exited review mode | Codex_thread_history_builder | golden 文件 | none known |
| error turn status gate | thread_history.rs handle_error | Codex_thread_history_builder | 状态对比 | none known |
| turn aborted complete matching | thread_history.rs handle_turn_{aborted,complete} | Codex_thread_history_builder | 状态对比 | none known |
| thread rollback renumber | thread_history.rs handle_thread_rollback | Codex_thread_history_builder | 状态对比 | none known |
| hook prompt response item | protocol/src/items.rs parse_hook_prompt_message | Codex_thread_history_builder | golden 文件 | new id injected |
| turn item index threshold | thread_history.rs TurnItemIndex | Codex_thread_history_builder | 状态对比 | none known |
| goal replace insert budget | state/src/runtime/goals.rs replace/insert_thread_goal | Codex_state_runtime_workers | 状态对比 | uuid/clock injected |
| goal update arms | state/src/runtime/goals.rs update_thread_goal | Codex_state_runtime_workers | 状态对比 | clock injected |
| goal accounting modes | state/src/runtime/goals.rs account_thread_goal_usage | Codex_state_runtime_workers | 状态对比 | clock injected |
| goal deferral snapshot | state/src/runtime/goals.rs snapshot/deferral | Codex_state_runtime_workers | 状态对比 | none known |
| log insert prune partitions | state/src/runtime/logs.rs insert_logs/prune_logs_after_insert | Codex_state_runtime_workers | 状态对比 | none known |
| log query filters | state/src/runtime/logs.rs query_logs/max_log_id | Codex_state_runtime_workers | oracle 字节 | none known |
| feedback logs assembly | state/src/runtime/logs.rs query_feedback_logs | Codex_state_runtime_workers | golden 文件 | timestamp injected |
| thread paginated promotion | state/src/runtime/threads.rs mark_thread_paginated | Codex_state_runtime_workers | 状态对比 | none known |
| spawn edge graph queries | state/src/runtime/threads.rs spawn edges | Codex_state_runtime_workers | 状态对比 | none known |
| thread upsert conflict arms | state/src/runtime/threads.rs upsert_thread_metadata | Codex_state_runtime_workers | 状态对比 | timestamps injected |
| thread timestamp allocation | state/src/runtime/threads.rs allocate_thread_timestamp | Codex_state_runtime_workers | 状态对比 | none known |
| thread delete strict order | state/src/runtime/threads.rs delete_threads_strict | Codex_state_runtime_workers | 状态对比 | none known |
| memory startup claim scan | state/src/runtime/memories.rs claim_stage1_jobs_for_startup | Codex_state_runtime_workers | 状态对比 | clock injected |

Remaining long tail (honest list):
- Actual execution of registered tests/goldens/scan registry
  (291 surfaces) still deferred; verdicts not-run.
  This is live/differential work, not untranscribed semantics.
- Semantic surface: thread_history builder and state runtime
  worker bodies (threads/memories/logs/goals) now transcribed;
  remaining named partials are permissions FS-policy fact
  gathering behind injected probes and image decoding behind
  the injected loader, plus prompts/models precision corners
  already registered in earlier rounds.
- Modelled deltas: UUID/clock/timestamp-render injection,
  plan execution vs sqlx pools, hook-prompt XML entity shape,
  source-JSON spawn-parent extraction, same-target/glob/
  enforcement/temp-grant deltas from earlier rounds.
- IDNA/Ryu/COVER/zstd/ts_number deltas unchanged.

## Owning-crate census + FS facts + model precision (T2 protocol round 26, 2026-12-23; census/transcription only)

File+function census (upstream 52baeae; non-test = not
tests/, *_tests.rs, tests.rs; fn/pub-fn lexical; absent =
pub fn name not an identifier in occx/lib/protocol/*.ml at
round start, 90 files / 133,235 lines; absent is an upper
bound -- type-prefixed renames, with_* builders and
trait-impl duplicates counted separately):

| crate | scope | files | non-test | lines | fn | pub fn | absent | prefixed | with_* | dup |
|---|---|---|---|---|---|---|---|---|---|---|
| protocol | owning | 97 | 70 | 31,703 | 1,129 | 568 | 159 | 85 | 11 | 16 |
| history | owning | 19 | 14 | 3,445 | 145 | 84 | 34 | 8 | 0 | 0 |
| rollout | owning | 52 | 32 | 12,213 | 460 | 228 | 88 | 5 | 16 | 0 |
| state | owning | 78 | 53 | 25,174 | 689 | 320 | 152 | 7 | 15 | 6 |
| prompts | owning | 32 | 21 | 2,502 | 116 | 70 | 0 | 0 | 0 | 0 |
| app-server-protocol | shared | 98 | 77 | 31,584 | 661 | 173 | 44 | 9 | 0 | 12 |
| utils/absolute-path | owning | 4 | 3 | 1,011 | 80 | 26 | 16 | 2 | 1 | 0 |
| utils/string | owning | 4 | 3 | 515 | 35 | 15 | 0 | 0 | 0 | 0 |
| utils/output-truncation | owning | 2 | 1 | 543 | 22 | 13 | 0 | 0 | 0 | 0 |
| utils/json-equality | owning | 2 | 1 | 249 | 9 | 1 | 0 | 0 | 0 | 0 |
| utils/path-uri | owning | 14 | 9 | 2,313 | 130 | 71 | 21 | 14 | 1 | 1 |
| utils/model-facing-id | owning | 4 | 3 | 389 | 28 | 19 | 5 | 0 | 0 | 0 |
| utils/redacted-string | owning | 1 | 1 | 72 | 8 | 1 | 0 | 0 | 0 | 0 |
| utils/image | other track | 5 | 4 | 1,008 | 39 | 11 | 9 | 1 | 0 | 0 |

Owning totals: 309 files, 211 non-test, 1,416 pub fns,
475 absent-name upper bound (mostly prefixed renames /
builders / record-plan forms; audited named residuals
below are the semantic remainder). Core 4 crates: 169
non-test modules, all [x] above. prompts: 0 absent --
precision cleared by census.

New modules (1,533 lines, each <= 2,000; dune synced):
- codex_permissions_filesystem_facts (776): permissions
  FS fact gathering host form -- io ErrorKind naming,
  metadata/symlink_metadata/is_dir/is_file (regular-file
  only, correcting the earlier probe)/exists/try_exists
  + Linux ELOOP drop + PrepareLinuxMounts filter,
  read_link/canonicalize/read_to_string UTF-8 gate,
  AbsolutePathBuf construction (home expansion,
  absolutize, checked wording), canonicalize_preserving_
  symlinks with upstream preserve-logical semantics
  (round-14 helper resolves all components; delta
  registered, old helper untouched), normalize_system_
  aliases, normalize_effective_absolute_path, Tmpdir/
  SlashTmp facts, gitdir pointer + log wording, default
  read-only subpaths host form, ambient nested-project
  retain facts, host wiring for both injected probes,
  missing_prefix/physical_path host forms.
- codex_model_catalog_precision (366): ServiceTier
  request values, supports_fast_mode, supports_service_
  tier (Flex always), service_tier_for_request,
  filter_by_auth, mark_default_by_picker_visibility,
  SkillCatalogLayout::is_grouped, cost-budget effective
  refresh, saturating usable context window, legacy
  base_instructions promotion + error wording,
  From<ModelInfo> for ModelPreset, test_model fixture.
- codex_owning_crate_census (301): census table above +
  residual verdict classification.
- codex_scan_registry_census_precision (90): 34 new scan
  entries (291 -> 325 registered surfaces), incl. the
  standing filename-norm entry. Registration only.

Reuse: Aux path normalization/join/parent, Protected and
Policy_queries probe record shapes, Path_uri Windows
device-path normalization, openai_models/config_types
record types, Codex_json shape (ococ lib/json.ml). No
dune dependency on ocaml_opencode_lib. Copy-first: error
wording, log lines, constants, tier spellings verbatim
(values in code only). Parse sanity only (ocamlc
-dparsetree, no syntax errors); dune build left to the
coordinator; no network/login/dialogue testing, no
differential execution.

Residual verdicts (semantic vs byte-verify):
- permissions FS facts: semantic done this round;
  byte/state verify remains.
- image decoding: semantic done in tools track
  (Codex_image_decision/Codex_image_pixel_codec);
  pixel codec host, encoded bytes byte-verify.
- prompts precision: cleared (70/70 pub fn names).
- models precision: semantic done this round;
  byte/state verify remains.
- IDNA: semantic done; Unicode 15.1.0 vs pinned
  idna_adapter/icu version delta, oracle byte-verify.
- Ryu: semantic done + 601 literal split constants +
  audit fn; audit execution is byte-verify.
- zstd: decode semantic done; encoder byte-identity
  with libzstd not claimed (modelled candidate order/
  price cadence), byte-verify remains.
- ts_number: semantic done (float + 11-field retype
  plan); integrator application remains.
- app-server runtime: other track (shared crate).

Cleared state: zero named semantic residuals remain in
owning scope (Codex_owning_crate_census.
semantic_residual_cleared, no Semantic_remaining
verdict). Remaining classes: byte-verify, host-codec,
integrator, version-delta, other-track, plus execution
of 325 registered scan surfaces (not-run). Absent-name
count (475) is registration data for the differential
loop, not a semantic backlog claim.

### Differential 差异面扫描清单 (本轮新增 34 条, 只登记不执行)

| 差异面 | 上游来源 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|
| filename-norm standing scan | occx/lib/protocol/*.ml filenames | Codex_scan_registry_census_precision | golden 文件 | none known |
| owning crate census counts | owning crates file+pub-fn census | Codex_owning_crate_census | golden 文件 | lexical fn count |
| residual verdict classification | round-25 honest list | Codex_owning_crate_census | 状态对比 | none known |
| io error kind naming | std::io::ErrorKind | Codex_permissions_filesystem_facts | oracle 字节 | none known |
| metadata facts symlink dir file | std::fs metadata/symlink_metadata | Codex_permissions_filesystem_facts | 状态对比 | none known |
| try exists eloop drop | permissions.rs prepared-entry filter | Codex_permissions_filesystem_facts | 状态对比 | linux arm |
| prepare mounts exists filter | permissions.rs PrepareLinuxMounts | Codex_permissions_filesystem_facts | 状态对比 | none known |
| read to string utf8 gate | std::fs::read_to_string | Codex_permissions_filesystem_facts | oracle 字节 | none known |
| absolutize normalize path | utils/absolute-path absolutize.rs | Codex_permissions_filesystem_facts | oracle 字节 | windows arm data |
| maybe expand home directory | utils/absolute-path lib.rs | Codex_permissions_filesystem_facts | oracle 字节 | none known |
| from absolute path checked | utils/absolute-path lib.rs | Codex_permissions_filesystem_facts | oracle 字节 | none known |
| canonicalize preserving symlinks | utils/absolute-path lib.rs | Codex_permissions_filesystem_facts | 状态对比 | round-14 helper delta |
| canonicalize existing preserving | utils/absolute-path lib.rs | Codex_permissions_filesystem_facts | 状态对比 | none known |
| normalize system aliases | utils/absolute-path system_aliases.rs | Codex_permissions_filesystem_facts | 状态对比 | macos alias shape |
| normalize effective absolute path | permissions.rs | Codex_permissions_filesystem_facts | 状态对比 | none known |
| tmpdir slash tmp special facts | permissions.rs special path | Codex_permissions_filesystem_facts | 状态对比 | env injected |
| gitdir pointer host facts | permissions.rs gitdir pointer | Codex_permissions_filesystem_facts | oracle 字节 | log wording |
| default read only subpaths host | permissions.rs default subpaths | Codex_permissions_filesystem_facts | 状态对比 | none known |
| ambient nested project facts | permissions.rs ambient retain | Codex_permissions_filesystem_facts | 状态对比 | none known |
| host probe wiring | protected_targets/policy_queries probes | Codex_permissions_filesystem_facts | 状态对比 | none known |
| missing prefix physical path host | protected_targets.rs | Codex_permissions_filesystem_facts | 状态对比 | none known |
| service tier request values | config_types.rs ServiceTier | Codex_model_catalog_precision | oracle 字节 | none known |
| preset supports fast mode | openai_models.rs ModelPreset | Codex_model_catalog_precision | oracle 字节 | none known |
| info supports service tier flex | openai_models.rs ModelInfo | Codex_model_catalog_precision | oracle 字节 | none known |
| service tier for request | openai_models.rs ModelInfo | Codex_model_catalog_precision | oracle 字节 | none known |
| filter by auth | openai_models.rs ModelPreset | Codex_model_catalog_precision | 状态对比 | none known |
| mark default picker visibility | openai_models.rs ModelPreset | Codex_model_catalog_precision | 状态对比 | none known |
| skill catalog layout grouped | openai_models.rs SkillCatalogLayout | Codex_model_catalog_precision | oracle 字节 | none known |
| cost budget effective refresh | openai_models.rs PersistentCostBudget | Codex_model_catalog_precision | oracle 字节 | none known |
| usable window saturating | openai_models.rs ModelInfo | Codex_model_catalog_precision | oracle 字节 | wrap delta older helper |
| legacy base promotion | openai_models.rs deserialize legacy base | Codex_model_catalog_precision | oracle 字节 | none known |
| preset of model info | openai_models.rs From ModelInfo | Codex_model_catalog_precision | golden 文件 | none known |
| image decoding verdict | utils/image lib/sanitizer/error | Codex_owning_crate_census | 状态对比 | host codec |
| idna ryu zstd ts number verdicts | idna/ryu/libzstd/ts_number | Codex_owning_crate_census | 状态对比 | version/byte deltas |

## Differential loop first pass verdicts (T2 protocol, 2026-12-23, head 34a5b8f7)

Registration only; true diffs recorded, not fixed. No semantic
code changed. Machine-readable mirror:
`codex_differential_verdict_registry.ml` (same verdicts).
Oracle codex-cli 0.164.0-alpha.9 vs source 52baeae
(CONTRACT §7); occx binary `_build/default/occx/bin/main.exe`
as-is (no dune build). Isolated
`CODEX_HOME=~/workspace/occx-scan-home/protocol`
(oracle/occx/mock-oracle/mock-occx homes), mock ports
18201/18202, dummy mock env key only, no real login.
One unintended oracle exec without mock config attempted
wss://api.openai.com with empty credentials and got 401;
not repeated, no credential sent.

Scope note: registry modules hold **326** entries, not 325
(policy_records 37 vs 36 claimed; filename-norm standing
scan registered 5x; prompts_state 29 entries have no
COVERAGE table). All 326 verdicted below.

**Counts: consistent 172 / version-drift 16 / true-diff 128 / blocked-live 10 / total 326.**

### Batch evidence

| batch | evidence | result |
|---|---|---|
| E1 binary | --version; features list; login status; debug models/prompt-input; generate-ts/json-schema; oracle captures | version identical; occx captures 3 exact/66 registered/0 fail (oracle reproduces its captures); features/debug/generate/login-status are vertical-slice stubs in occx (oracle: 182 features, 658607B models, 63506B prompt-input, 748 TS + 318 JSON files) |
| E2 app-server stdio | initialize, thread/list, model/list, unknown method, config/read (stdin held open; EOF races oracle) | occx userAgent `codex_cli_rs/0.0.0-p0` vs oracle `scan/0.164.0-alpha.9 (Ubuntu 24.4.0; x86_64) xterm-256color (scan; 0.1)`; no remoteControl/status/changed; thread/list no readStates; model/list empty vs 8; config/read 26 camelCase keys + layers:null vs 106 snake_case; unknown-method list occx 200 = source vs oracle 177 (drift) |
| E3 mock SSE | exec --json hi, same SSE golden, request capture | usage + agent_message shape identical; occx request input 1 vs 4 items, tools 1 vs 9, no client_metadata/reasoning, no item_0 metadata error; stdout 351B vs 548B |
| E4 golden bytes | schema dirs, templates, filename scan | source TS 851/JSON 335 vs oracle-generated 748/318 (673/748 and 241/318 byte-same, rest drift); occx lib type names 849/849, schema stems 335/335; prompt templates 20/20 head-verbatim; filename-norm clean |
| E5 source static | upstream strings/pub-fns vs occx protocol lib, module resolution | median string presence 0.40 (tests/SQL fragments/format pieces inflate denominator; same-basename over-inclusion) -- used for density, never sole verdict; SQL-body absence is the strong signal (goals 2/72, logs 7/133, threads 23/290, queue 0/12, sections 0/18) |
| E6 selfcheck | existing codex_protocol_selfcheck.exe | 58 checks pass (uuid/session_meta/response_item/event_msg/rollout/zstd/state migrations 64/6 runtime dbs in lib) |
| E7 state | homes after E2/E3, sqlite tables/migrations, rollout | oracle creates state_5/logs_2/goals_1/memories_1/queue_1/thread_history_1 sqlite (state migrations 61 vs source 64 = drift; thread_history 8 vs 11); occx binary creates none; rollout occx 5 lines/1093B vs oracle 14/35046B, no ordinal/world_state/turn_context/thread_settings_applied/item_completed/token_count/task_started/task_complete, session_meta missing context_window/runtime_workspace_roots/thread_source |

Verdict rule: consistent = matches source, no probe
contradicts; version-drift = occx follows source, oracle
older; true-diff = differs from both (unwired surface,
modelled/injected approximation, missing bodies, probe
mismatch); blocked-live = real auth/backend, macOS/
Windows host, or unpinned host codec/formatter/pydantic.

### True diffs by density (all, descending)

- d120 #0 protocol serde wire types -- E2/E3 config/read camelCase+26 keys vs oracle snake+106; rollout event variants not persisted
- d114 #8 rollout listing/search/session index -- E2 thread/list missing readStates; E7 no state sqlite
- d114 #286 thread paginated promotion -- E5 thread SQL bodies largely absent (23/290, fn 17/39)
- d114 #287 spawn edge graph queries -- E5 spawn-edge SQL absent
- d114 #288 thread upsert conflict arms -- E5 thread upsert SQL absent
- d114 #289 thread timestamp allocation -- E5 thread timestamp SQL absent
- d114 #290 thread delete strict order -- E5 thread delete SQL absent
- d112 #11 state log db + telemetry shape -- E7 no logs_2.sqlite created by occx binary
- d103 #7 rollout JSONL envelope -- E3 rollout 5 lines/1093B vs oracle 14/35046B; no ordinal/world_state/turn_context/token_usage_record
- d100 #298 prepare mounts exists filter -- E5 host FS facts behind injected probes (16/158 strings); wiring #311
- d100 #309 default read only subpaths host -- E5 host FS facts behind injected probes; wiring #311
- d100 #310 ambient nested project facts -- E5 host FS facts behind injected probes; wiring #311
- d95 #10 state sqlite schema + migrations -- E7 occx creates no sqlite (oracle 6 dbs); lib selfcheck only
- d90 #4 models + openai models -- E3 request input 1 vs 4 items, tools 1 vs 9, no client_metadata/reasoning
- d72 #39 realtime + request user input/permissions -- E3 request_user_input absent from occx tools array (1 vs 9)
- d70 #291 memory startup claim scan -- E5 memory claim SQL absent (14/396)
- d66 #283 log insert prune partitions -- E5 log SQL bodies absent (7/133); E7 no logs db
- d66 #284 log query filters -- E5 log query SQL absent (7/133)
- d66 #285 feedback logs assembly -- E5 feedback log SQL absent (7/133)
- d63 #243 project cursor and list query -- E5 SQL query bodies absent (7/58 strings)
- d63 #244 project mutation decisions -- E5 SQL mutation bodies absent
- d63 #246 attachment validation cursors -- E5 attachment SQL/fns absent (3/34, fn 0/5)
- d61 #133 event mapping dynamic + collab arms -- E2 app-server mapping surface: model/list empty, config/read shape
- d61 #134 event mapping delta arms -- E2 delta/notification surface: remoteControl/status/changed absent
- d61 #135 event mapping item started/completed -- E2 item started/completed notifications absent in stdio probe
- d61 #249 remote enrollment upsert -- E5 remote enrollment SQL absent (3/35, fn 0/4)
- d60 #160 sqlite config constructors + runtime db paths -- E7 runtime db paths not created by occx binary
- d60 #162 sqlite pool open plans -- E7 no sqlite pools opened by occx binary
- d60 #250 rollout migration frontier -- E5 migration frontier fns absent (fn 0/5)
- d60 #307 tmpdir slash tmp special facts -- explicit modelled/injected delta: env injected
- d60 #308 gitdir pointer host facts -- explicit modelled/injected delta: log wording
- d59 #3 config types -- E2 config/read shape (see #0)
- d59 #166 rollout images standalone entry plans -- E5 SQL bodies absent (0/14 strings); standalone plans only
- d59 #245 queue reorder and caps -- E5 queue SQL absent (0/12 strings)
- d59 #247 section ordering arithmetic -- E5 section SQL absent (0/18, fn 0/4)
- d59 #279 goal replace insert budget -- E5 goal SQL bodies absent (2/72 strings)
- d59 #280 goal update arms -- E5 goal SQL bodies absent (2/72)
- d59 #281 goal accounting modes -- E5 goal SQL bodies absent (2/72)
- d59 #282 goal deferral snapshot -- E5 goal SQL bodies absent (2/72)
- d57 #5 items -- E3 missing item_0 metadata error item; message id absent in request
- d56 #42 dynamic tools + plan tool + tool name -- E3 tools array 1 vs 9
- d56 #138 thread item payload from turn item -- E2 thread item payload via thread/list readStates absent
- d56 #248 read state publish cas -- E5 read-state CAS body absent (fn 0/3); E2 readStates missing
- d55 #43 agent path / environment / capabilities -- E5 occx module mapping is Codex_regexp_pydantic_interpreter (wrong-family module); fn 16/101
- d54 #252 guardian feedback retention -- E5 guardian feedback SQL absent (0/6)
- d52 #14 precomputed exports -- E1 precomputed export path unwired (generate stub)
- d52 #98 auth mode wire + backend predicates -- E1 login status unwired stub vs oracle 'Not logged in' exit1
- d50 #12 app-server TS schema generation -- E1 generate-ts unwired stub exit1 vs oracle 748 files
- d50 #13 app-server JSON schema generation -- E1 generate-json-schema unwired stub vs oracle 318 files
- d50 #46 state memories/goals/logs runtime -- E7 state runtime bodies not created/driven by occx binary (no sqlite); SQL bodies absent
- d50 #47 state thread sections/projects/read state -- E7 thread sections/projects/read-state not in occx binary state; E2 readStates missing
- d50 #58 mcp tool result truncation -- E3 no mcp/dynamic tools in occx request
- d50 #61 rollout recorder writer lock + ordinal -- E3 rollout lines have no ordinal field
- d50 #125 round20 golden suites registration -- registry module field resolves to no occx module; execution deferred
- d50 #149 live projection observe delta accumulation -- E2 live projection notifications absent (remoteControl/status/changed)
- d50 #150 live projection retention + eviction -- E2 live projection retention not observable in binary
- d50 #151 live projection command output cap -- E2 live projection cap not observable in binary
- d50 #293 owning crate census counts -- E5 registry count mismatch: 326 entries vs claimed 325 (policy_records 37 vs 36)
- d50 #294 residual verdict classification -- E5 residual classification had all verdicts not-run before this pass
- d50 #311 host probe wiring -- E5 host probe wiring explicitly not wired
- d43 #211 approved prefixes formatting limits -- explicit modelled/injected delta: json quoting modelled
- d43 #241 local image content items -- explicit modelled/injected delta: decoder injected
- d35 #156 retained saved retention + source identity -- explicit modelled/injected delta: ptr identity modelled
- d28 #9 rollout compression (zstd frames) -- explicit modelled/injected delta: libzstd via zstd 0.13.3/zstd-safe 7.2.4; encoder byte-identity not claimed
- d21 #2 permission profiles + intersection -- explicit modelled/injected delta: Windows/glob enforcement modelled
- d21 #136 event mapping exec/patch/mcp/terminal arms -- explicit modelled/injected delta: utf8-lossy modelled
- d21 #137 event mapping unsupported event unreachable -- explicit modelled/injected delta: exception vs panic modelled
- d20 #35 sandbox projection input contract -- explicit modelled/injected delta: bwrap/seatbelt rendering is sandbox track's
- d20 #109 legacy command begin/end + in-progress decline -- explicit modelled/injected delta: duration wire shape modelled
- d20 #110 legacy dynamic tool request/response -- explicit modelled/injected delta: duration wire shape modelled
- d20 #139 rollout list cursor parse/serialize -- explicit modelled/injected delta: offset normalization modelled
- d20 #142 rollout list cwd/provider/source filters -- explicit modelled/injected delta: path normalization modelled POSIX
- d20 #146 rollout list traverse pagination + scan cap -- explicit modelled/injected delta: fs traversal injected
- d20 #147 rollout list find path decision flow -- explicit modelled/injected delta: db/fs/search injected
- d20 #158 permissions materialize path-uris guard -- explicit modelled/injected delta: home-relative detection modelled
- d20 #219 grants root write entry form -- explicit modelled/injected delta: same-target modelled
- d20 #223 workspace write metadata carveouts -- explicit modelled/injected delta: fs probe injected
- d20 #225 read deny matcher constructors -- explicit modelled/injected delta: glob modelled
- d20 #229 semantic equivalence signature -- explicit modelled/injected delta: enforcement modelled
- d20 #230 direct runtime enforcement need -- explicit modelled/injected delta: fs probe injected
- d20 #233 compatibility sandbox policy -- explicit modelled/injected delta: temp grants modelled
- d20 #297 try exists eloop drop -- explicit modelled/injected delta: linux arm
- d18 #155 error constructors + debug/downcast/kind -- explicit modelled/injected delta: debug rendering modelled
- d17 #277 hook prompt response item -- explicit modelled/injected delta: new id injected
- d12 #157 image dimensions + externalize/hydrate plans -- explicit modelled/injected delta: store IO injected
- d11 #53 utils/string metric tag / uuid / markdown suffix -- explicit modelled/injected delta: regex_lite leftmost match modelled by scanner
- d11 #206 permissions sandbox section rendering -- explicit modelled/injected delta: template parse modelled
- d10 #16 pydantic error wording + truncation -- explicit modelled/injected delta: pydantic truncation modelled, not core-verified
- d10 #18 serde_json float rendering (Ryu) -- known delta: literal table vs generated audit registered
- d10 #19 serde_json error positions -- explicit modelled/injected delta: error column model not core-verified
- d10 #20 IDNA UTS46 + bidi + CONTEXTJ -- explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived; pinned icu may be newer
- d10 #21 emoji data + RGI sequences -- explicit modelled/injected delta: table Unicode 17.0
- d10 #22 redact word-boundary tables -- explicit modelled/injected delta: table Unicode 17.0
- d10 #27 crate goldens (registered tests) -- explicit modelled/injected delta: execution deferred by hard rule
- d10 #29 COVER dictionary training -- explicit modelled/injected delta: trainer byte-identity not claimed; tie-break contract in r17 optimal module
- d10 #30 zstd entropy table selection -- explicit modelled/injected delta: cost model modelled; repeat mode added r17
- d10 #31 zstd optimal parser (btopt/btultra) -- explicit modelled/injected delta: candidate order + price refresh modelled
- d10 #48 utils/path-uri goldens (98 tests) -- explicit modelled/injected delta: url-crate IDNA host rewriting modelled (r5)
- d10 #49 utils/absolute-path goldens (35 tests) -- explicit modelled/injected delta: 1 ignored test upstream
- d10 #54 utils/json-equality equivalent -- explicit modelled/injected delta: depth-64 decline + repeated-key ambiguity
- d10 #56 secrets sanitizer + local store goldens (12 tests) -- explicit modelled/injected delta: redact word table Unicode 17.0 (r15)
- d10 #60 combined protocol-track goldens (1,513 tests) -- explicit modelled/injected delta: execution deferred by hard rule
- d10 #69 zstd dictionary finalize + shrink -- explicit modelled/injected delta: trainer byte-identity not claimed
- d10 #70 idna domain_to_ascii checked (bidi+contextj) -- explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived
- d10 #71 serde strict derive edges -- explicit modelled/injected delta: error columns modelled (r16)
- d10 #73 turn metadata activity extractor -- explicit modelled/injected delta: trim is ASCII-shape vs Unicode Pattern_White_Space
- d10 #80 turn metadata MCP display/requires-full-item -- explicit modelled/injected delta: url crate parse modelled
- d10 #81 turn metadata MCP resources declared + legacy -- explicit modelled/injected delta: url normalization modelled
- d10 #85 turn metadata drive card -- explicit modelled/injected delta: url crate parse modelled
- d10 #86 turn metadata site + site schedule cards -- explicit modelled/injected delta: chrono RFC3339 modelled
- d10 #89 turn metadata list params/entry/page shapes -- explicit modelled/injected delta: paging body is app-server track's
- d10 #90 extractor golden suites (mcp/activity/agents/attachments/images/extraction) -- explicit modelled/injected delta: execution deferred by hard rule
- d10 #92 thread_data Thread compat decoder -- explicit modelled/injected delta: turns decode delegated
- d10 #94 realtime history params/response contract -- known delta: projection read path is app-server/state tracks'
- d10 #117 rollout policy item-completed legacy keep set -- explicit modelled/injected delta: extension sleep shape modelled
- d10 #126 command presentation redaction + shlex join -- explicit modelled/injected delta: shlex quoting modelled
- d10 #127 command actions path-uri projection -- explicit modelled/injected delta: PathUri join modelled lexically
- d10 #128 file change builders + patch conversion sort -- explicit modelled/injected delta: pathUri qualification modelled
- d10 #130 guardian item synthesis declines -- explicit modelled/injected delta: execve parse_command classifier modelled
- d10 #132 file update change display paths/label/diff body -- explicit modelled/injected delta: environment URI rendering modelled
- d10 #152 turn items view summary projection -- explicit modelled/injected delta: kind is_prompt set modelled
- d10 #167 protected link paths symlink chains -- explicit modelled/injected delta: fs probes injected
- d10 #168 metadata link paths + resolve denied path -- explicit modelled/injected delta: fs probes injected
- d10 #170 ambient metadata protection fallback -- explicit modelled/injected delta: fs probes injected
- d10 #203 description prefix budget over maps -- explicit modelled/injected delta: unicode trim modelled
- d10 #212 bounded heading validation -- explicit modelled/injected delta: unicode control modelled
- d10 #254 build turns from rollout items -- explicit modelled/injected delta: uuid injected
- d10 #303 canonicalize preserving symlinks -- explicit modelled/injected delta: round-14 helper delta

### Version drift

- #36 experimental API surface -- E2 unknown-method list occx 200 = source 52baeae vs oracle 177 (+23 source-newer)
- #44 state crate goldens (267 tests) -- E7 oracle state_5 migrations=61 vs source/occx-lib 64; thread_history 8 vs 11
- #45 state migrations goldens -- E7 migration count drift 61 vs 64 (checksum stamp modelled)
- #67 app-server protocol experimental derive -- E4 schema surface: oracle TS 748/JSON 318 vs source 851/335; occx lib names 849/849,335/335
- #202 multi-agent tool by-name selection -- E1/E4 model catalog: source 15 slugs vs oracle 11; occx lib has new slugs, debug models unwired
- #313 service tier request values -- catalog content drift (source 15 vs oracle 11 slugs)
- #314 preset supports fast mode -- catalog content drift
- #315 info supports service tier flex -- catalog content drift
- #316 service tier for request -- catalog content drift
- #317 filter by auth -- catalog content drift
- #318 mark default picker visibility -- catalog content drift
- #319 skill catalog layout grouped -- catalog content drift
- #320 cost budget effective refresh -- catalog content drift
- #321 usable window saturating -- catalog drift + older-helper wrap delta
- #322 legacy base promotion -- catalog content drift
- #323 preset of model info -- catalog content drift

### Blocked-live

- #15 python SDK generated types -- delta=pydantic version on oracle machine; needs host/live oracle not available in isolation
- #28 SDK sample runner -- delta=network/login gates; spawn injected; needs host/live oracle not available in isolation
- #32 generated-code formatting (prettier/ruff) -- delta=formatter versions on oracle machine; needs host/live oracle not available in isolation
- #34 macOS ACL / Windows guard predicates -- delta=platform guards modelled on Linux; needs host/live oracle not available in isolation
- #68 generated python SDK model_dump -- delta=pydantic version on oracle machine; needs host/live oracle not available in isolation
- #169 seatbelt allows_grant + denial spellings -- delta=macOS-only upstream, modelled; needs host/live oracle not available in isolation
- #300 absolutize normalize path -- delta=windows arm data; needs host/live oracle not available in isolation
- #305 normalize system aliases -- delta=macos alias shape; needs host/live oracle not available in isolation
- #324 image decoding verdict -- delta=host codec; needs host/live oracle not available in isolation
- #325 idna ryu zstd ts number verdicts -- delta=version/byte deltas; needs host/live oracle not available in isolation

### Per-entry verdicts (grouped by registry batch)

#### codex_differential_scan_registry (44: consistent 12, drift 1, true 27, blocked 4)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 0 | protocol serde wire types | true | 120 | E2/E3 config/read camelCase+26 keys vs oracle snake+106; rollout event variants not persisted |
| 1 | approvals wire types | consistent | 0 | E5 module+upstream resolve; strings 26/32 fn 4/6; batch probe no contrary evidence |
| 2 | permission profiles + intersection | true | 21 | explicit modelled/injected delta: Windows/glob enforcement modelled |
| 3 | config types | true | 59 | E2 config/read shape (see #0) |
| 4 | models + openai models | true | 90 | E3 request input 1 vs 4 items, tools 1 vs 9, no client_metadata/reasoning |
| 5 | items | true | 57 | E3 missing item_0 metadata error item; message id absent in request |
| 6 | history compaction + retained context | consistent | 0 | E5 module+upstream resolve; strings 10/34 fn 27/61; batch probe no contrary evidence |
| 7 | rollout JSONL envelope | true | 103 | E3 rollout 5 lines/1093B vs oracle 14/35046B; no ordinal/world_state/turn_context/token_usage_record |
| 8 | rollout listing/search/session index | true | 114 | E2 thread/list missing readStates; E7 no state sqlite |
| 9 | rollout compression (zstd frames) | true | 28 | explicit modelled/injected delta: libzstd via zstd 0.13.3/zstd-safe 7.2.4; encoder byte-identity not claimed |
| 10 | state sqlite schema + migrations | true | 95 | E7 occx creates no sqlite (oracle 6 dbs); lib selfcheck only |
| 11 | state log db + telemetry shape | true | 112 | E7 no logs_2.sqlite created by occx binary |
| 12 | app-server TS schema generation | true | 50 | E1 generate-ts unwired stub exit1 vs oracle 748 files |
| 13 | app-server JSON schema generation | true | 50 | E1 generate-json-schema unwired stub vs oracle 318 files |
| 14 | precomputed exports | true | 52 | E1 precomputed export path unwired (generate stub) |
| 15 | python SDK generated types | blocked | 0 | delta=pydantic version on oracle machine; needs host/live oracle not available in isolation |
| 16 | pydantic error wording + truncation | true | 10 | explicit modelled/injected delta: pydantic truncation modelled, not core-verified |
| 17 | record codecs (generated) | consistent | 0 | E5 module+upstream resolve; strings 0/1 fn 0/0; batch probe no contrary evidence |
| 18 | serde_json float rendering (Ryu) | true | 10 | known delta: literal table vs generated audit registered |
| 19 | serde_json error positions | true | 10 | explicit modelled/injected delta: error column model not core-verified |
| 20 | IDNA UTS46 + bidi + CONTEXTJ | true | 10 | explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived; pinned icu may be newer |
| 21 | emoji data + RGI sequences | true | 10 | explicit modelled/injected delta: table Unicode 17.0 |
| 22 | redact word-boundary tables | true | 10 | explicit modelled/injected delta: table Unicode 17.0 |
| 23 | ECMA pattern semantics | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 24 | path URI / absolute path types | consistent | 0 | E5 module+upstream resolve; strings 230/457 fn 30/59; batch probe no contrary evidence |
| 25 | shell environment + sanitized git url | consistent | 0 | E5 module+upstream resolve; strings 54/79 fn 6/8; batch probe no contrary evidence |
| 26 | num format + budget units | consistent | 0 | E5 module+upstream resolve; strings 0/4 fn 3/3; batch probe no contrary evidence |
| 27 | crate goldens (registered tests) | true | 10 | explicit modelled/injected delta: execution deferred by hard rule |
| 28 | SDK sample runner | blocked | 0 | delta=network/login gates; spawn injected; needs host/live oracle not available in isolation |
| 29 | COVER dictionary training | true | 10 | explicit modelled/injected delta: trainer byte-identity not claimed; tie-break contract in r17 optimal module |
| 30 | zstd entropy table selection | true | 10 | explicit modelled/injected delta: cost model modelled; repeat mode added r17 |
| 31 | zstd optimal parser (btopt/btultra) | true | 10 | explicit modelled/injected delta: candidate order + price refresh modelled |
| 32 | generated-code formatting (prettier/ruff) | blocked | 0 | delta=formatter versions on oracle machine; needs host/live oracle not available in isolation |
| 33 | sqlite quick-check + interrupt | consistent | 0 | E5 module+upstream resolve; strings 33/39 fn 23/28; batch probe no contrary evidence |
| 34 | macOS ACL / Windows guard predicates | blocked | 0 | delta=platform guards modelled on Linux; needs host/live oracle not available in isolation |
| 35 | sandbox projection input contract | true | 20 | explicit modelled/injected delta: bwrap/seatbelt rendering is sandbox track's |
| 36 | experimental API surface | drift | 0 | E2 unknown-method list occx 200 = source 52baeae vs oracle 177 (+23 source-newer) |
| 37 | archive codec | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 38 | ids (thread/session/response-item) | consistent | 0 | E5 module+upstream resolve; strings 6/10 fn 8/16; batch probe no contrary evidence |
| 39 | realtime + request user input/permissions | true | 72 | E3 request_user_input absent from occx tools array (1 vs 9) |
| 40 | guardian transcript + review format | consistent | 0 | E5 module+upstream resolve; strings 6/11 fn 2/2; batch probe no contrary evidence |
| 41 | memory citation + version | consistent | 0 | E5 module+upstream resolve; strings 3/4 fn 0/1; batch probe no contrary evidence |
| 42 | dynamic tools + plan tool + tool name | true | 56 | E3 tools array 1 vs 9 |
| 43 | agent path / environment / capabilities | true | 55 | E5 occx module mapping is Codex_regexp_pydantic_interpreter (wrong-family module); fn 16/101 |

#### codex_scan_registry_state_utils (28: consistent 11, drift 3, true 13, blocked 1)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 44 | state crate goldens (267 tests) | drift | 0 | E7 oracle state_5 migrations=61 vs source/occx-lib 64; thread_history 8 vs 11 |
| 45 | state migrations goldens | drift | 0 | E7 migration count drift 61 vs 64 (checksum stamp modelled) |
| 46 | state memories/goals/logs runtime | true | 50 | E7 state runtime bodies not created/driven by occx binary (no sqlite); SQL bodies absent |
| 47 | state thread sections/projects/read state | true | 50 | E7 thread sections/projects/read-state not in occx binary state; E2 readStates missing |
| 48 | utils/path-uri goldens (98 tests) | true | 10 | explicit modelled/injected delta: url-crate IDNA host rewriting modelled (r5) |
| 49 | utils/absolute-path goldens (35 tests) | true | 10 | explicit modelled/injected delta: 1 ignored test upstream |
| 50 | utils/output-truncation live body | consistent | 0 | E5 module+upstream resolve; strings 4/8 fn 13/13; batch probe no contrary evidence |
| 51 | utils/string truncation + approx tokens | consistent | 0 | E5 module+upstream resolve; strings 0/2 fn 7/7; batch probe no contrary evidence |
| 52 | utils/string json helpers | consistent | 0 | E5 module+upstream resolve; strings 2/11 fn 3/3; batch probe no contrary evidence |
| 53 | utils/string metric tag / uuid / markdown suffix | true | 11 | explicit modelled/injected delta: regex_lite leftmost match modelled by scanner |
| 54 | utils/json-equality equivalent | true | 10 | explicit modelled/injected delta: depth-64 decline + repeated-key ambiguity |
| 55 | utils/model-facing-id goldens (10 tests) | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 56 | secrets sanitizer + local store goldens (12 tests) | true | 10 | explicit modelled/injected delta: redact word table Unicode 17.0 (r15) |
| 57 | truncation policy budgets | consistent | 0 | E5 module+upstream resolve; strings 230/457 fn 30/59; batch probe no contrary evidence |
| 58 | mcp tool result truncation | true | 50 | E3 no mcp/dynamic tools in occx request |
| 59 | error context budget | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 60 | combined protocol-track goldens (1,513 tests) | true | 10 | explicit modelled/injected delta: execution deferred by hard rule |
| 61 | rollout recorder writer lock + ordinal | true | 50 | E3 rollout lines have no ordinal field |
| 62 | rollout reverse scanner + seekable reader | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 63 | history guardian checkpoint envelope | consistent | 0 | E5 module+upstream resolve; strings 2/3 fn 0/0; batch probe no contrary evidence |
| 64 | protocol parse_command + shell environment | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 65 | protocol network policy + request country | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 66 | protocol hooks + guardian transcript | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 67 | app-server protocol experimental derive | drift | 0 | E4 schema surface: oracle TS 748/JSON 318 vs source 851/335; occx lib names 849/849,335/335 |
| 68 | generated python SDK model_dump | blocked | 0 | delta=pydantic version on oracle machine; needs host/live oracle not available in isolation |
| 69 | zstd dictionary finalize + shrink | true | 10 | explicit modelled/injected delta: trainer byte-identity not claimed |
| 70 | idna domain_to_ascii checked (bidi+contextj) | true | 10 | explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived |
| 71 | serde strict derive edges | true | 10 | explicit modelled/injected delta: error columns modelled (r16) |

#### codex_scan_registry_turn_metadata (26: consistent 17, drift 0, true 9, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 72 | turn metadata extract dispatch + FORMAT tag | consistent | 0 | E5 module+upstream resolve; strings 0/1 fn 1/1; batch probe no contrary evidence |
| 73 | turn metadata activity extractor | true | 10 | explicit modelled/injected delta: trim is ASCII-shape vs Unicode Pattern_White_Space |
| 74 | turn metadata agents extractor + assignment preview | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 0/0; batch probe no contrary evidence |
| 75 | turn metadata attachments/steer extractor | consistent | 0 | E5 module+upstream resolve; strings 1/2 fn 0/0; batch probe no contrary evidence |
| 76 | turn metadata file edits patch budget + finish | consistent | 0 | E5 module+upstream resolve; strings 6/6 fn 2/2; batch probe no contrary evidence |
| 77 | turn metadata generated image extractor | consistent | 0 | E5 module+upstream resolve; strings 3/4 fn 0/0; batch probe no contrary evidence |
| 78 | turn metadata web search extractor | consistent | 0 | E5 module+upstream resolve; strings 4/4 fn 0/0; batch probe no contrary evidence |
| 79 | turn metadata MCP collect + receipt unwrap | consistent | 0 | E5 module+upstream resolve; strings 59/60 fn 0/0; batch probe no contrary evidence |
| 80 | turn metadata MCP display/requires-full-item | true | 10 | explicit modelled/injected delta: url crate parse modelled |
| 81 | turn metadata MCP resources declared + legacy | true | 10 | explicit modelled/injected delta: url normalization modelled |
| 82 | turn metadata provider credits | consistent | 0 | E5 module+upstream resolve; strings 59/60 fn 0/0; batch probe no contrary evidence |
| 83 | turn metadata native dynamic cards | consistent | 0 | E5 module+upstream resolve; strings 29/29 fn 0/0; batch probe no contrary evidence |
| 84 | turn metadata pages cards | consistent | 0 | E5 module+upstream resolve; strings 34/34 fn 0/0; batch probe no contrary evidence |
| 85 | turn metadata drive card | true | 10 | explicit modelled/injected delta: url crate parse modelled |
| 86 | turn metadata site + site schedule cards | true | 10 | explicit modelled/injected delta: chrono RFC3339 modelled |
| 87 | turn metadata browser/computer-use card | consistent | 0 | E5 module+upstream resolve; strings 85/85 fn 0/0; batch probe no contrary evidence |
| 88 | turn metadata record/card wire shapes | consistent | 0 | E5 module+upstream resolve; strings 11/18 fn 0/0; batch probe no contrary evidence |
| 89 | turn metadata list params/entry/page shapes | true | 10 | explicit modelled/injected delta: paging body is app-server track's |
| 90 | extractor golden suites (mcp/activity/agents/attachments/images/extraction) | true | 10 | explicit modelled/injected delta: execution deferred by hard rule |
| 91 | thread_data SessionSource/ThreadSource/history-mode conversions | consistent | 0 | E5 module+upstream resolve; strings 19/27 fn 1/1; batch probe no contrary evidence |
| 92 | thread_data Thread compat decoder | true | 10 | explicit modelled/injected delta: turns decode delegated |
| 93 | thread_data Turn/TurnError + misalignment redaction | consistent | 0 | E5 module+upstream resolve; strings 19/27 fn 1/1; batch probe no contrary evidence |
| 94 | realtime history params/response contract | true | 10 | known delta: projection read path is app-server/state tracks' |
| 95 | mappers v1 exec-one-off to v2 command/exec | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 96 | serde helpers empty-path/double-option/nullable schema | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 4/4; batch probe no contrary evidence |
| 97 | rollout image reference token gate | consistent | 0 | E5 module+upstream resolve; strings 7/9 fn 4/6; batch probe no contrary evidence |

#### codex_scan_registry_auth_rollout (28: consistent 23, drift 0, true 5, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 98 | auth mode wire + backend predicates | true | 52 | E1 login status unwired stub vs oracle 'Not logged in' exit1 |
| 99 | auth plan from_raw_value aliases + case folding | consistent | 0 | E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence |
| 100 | auth plan serde untagged case sensitivity | consistent | 0 | E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence |
| 101 | known plan display names | consistent | 0 | E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence |
| 102 | account plan family predicates | consistent | 0 | E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence |
| 103 | account plan serde other + no aliases | consistent | 0 | E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence |
| 104 | auth-to-account plan conversion | consistent | 0 | E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence |
| 105 | refresh token failed error display | consistent | 0 | E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence |
| 106 | legacy user message flatten + rebased elements | consistent | 0 | E5 module+upstream resolve; strings 21/133 fn 23/30; batch probe no contrary evidence |
| 107 | legacy agent message parts vs moderation | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 108 | legacy reasoning summary/raw gating | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 109 | legacy command begin/end + in-progress decline | true | 20 | explicit modelled/injected delta: duration wire shape modelled |
| 110 | legacy dynamic tool request/response | true | 20 | explicit modelled/injected delta: duration wire shape modelled |
| 111 | legacy collab begin/end matrix | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 112 | legacy file change + mcp begin/end declines | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 113 | legacy turn item + lifecycle dispatch | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 114 | legacy web search/image view/image generation/review | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence |
| 115 | rollout policy response item gates | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 116 | rollout policy event durable/legacy/transient sets | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 117 | rollout policy item-completed legacy keep set | true | 10 | explicit modelled/injected delta: extension sleep shape modelled |
| 118 | rollout policy paginated command output truncation | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 119 | rollout policy mcp arguments projection | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 120 | rollout policy mcp result/error truncation | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 121 | rollout policy envelope filter | consistent | 0 | E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence |
| 122 | history heartbeat origin classification | consistent | 0 | E5 module+upstream resolve; strings 9/10 fn 3/4; batch probe no contrary evidence |
| 123 | history heartbeat envelope parse bounds | consistent | 0 | E5 module+upstream resolve; strings 9/10 fn 3/4; batch probe no contrary evidence |
| 124 | history compaction checkpoint latest/usable/compatible | consistent | 0 | E5 module+upstream resolve; strings 0/1 fn 4/4; batch probe no contrary evidence |
| 125 | round20 golden suites registration | true | 50 | registry module field resolves to no occx module; execution deferred |

#### codex_scan_registry_item_projection (33: consistent 10, drift 0, true 23, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 126 | command presentation redaction + shlex join | true | 10 | explicit modelled/injected delta: shlex quoting modelled |
| 127 | command actions path-uri projection | true | 10 | explicit modelled/injected delta: PathUri join modelled lexically |
| 128 | file change builders + patch conversion sort | true | 10 | explicit modelled/injected delta: pathUri qualification modelled |
| 129 | command execution begin/end builders | consistent | 0 | E5 module+upstream resolve; strings 2/4 fn 15/15; batch probe no contrary evidence |
| 130 | guardian item synthesis declines | true | 10 | explicit modelled/injected delta: execve parse_command classifier modelled |
| 131 | guardian review notification started/completed | consistent | 0 | E5 module+upstream resolve; strings 2/4 fn 15/15; batch probe no contrary evidence |
| 132 | file update change display paths/label/diff body | true | 10 | explicit modelled/injected delta: environment URI rendering modelled |
| 133 | event mapping dynamic + collab arms | true | 61 | E2 app-server mapping surface: model/list empty, config/read shape |
| 134 | event mapping delta arms | true | 61 | E2 delta/notification surface: remoteControl/status/changed absent |
| 135 | event mapping item started/completed | true | 61 | E2 item started/completed notifications absent in stdio probe |
| 136 | event mapping exec/patch/mcp/terminal arms | true | 21 | explicit modelled/injected delta: utf8-lossy modelled |
| 137 | event mapping unsupported event unreachable | true | 21 | explicit modelled/injected delta: exception vs panic modelled |
| 138 | thread item payload from turn item | true | 56 | E2 thread item payload via thread/list readStates absent |
| 139 | rollout list cursor parse/serialize | true | 20 | explicit modelled/injected delta: offset normalization modelled |
| 140 | rollout list anchor skip semantics | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 141 | rollout list filesystem cursor sort keys | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 142 | rollout list cwd/provider/source filters | true | 20 | explicit modelled/injected delta: path normalization modelled POSIX |
| 143 | rollout list head summary scan | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 144 | rollout list build item gate + head projection | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 145 | rollout list session meta head errors | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 146 | rollout list traverse pagination + scan cap | true | 20 | explicit modelled/injected delta: fs traversal injected |
| 147 | rollout list find path decision flow | true | 20 | explicit modelled/injected delta: db/fs/search injected |
| 148 | rollout list filename selection + date parts | consistent | 0 | E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence |
| 149 | live projection observe delta accumulation | true | 50 | E2 live projection notifications absent (remoteControl/status/changed) |
| 150 | live projection retention + eviction | true | 50 | E2 live projection retention not observable in binary |
| 151 | live projection command output cap | true | 50 | E2 live projection cap not observable in binary |
| 152 | turn items view summary projection | true | 10 | explicit modelled/injected delta: kind is_prompt set modelled |
| 153 | thread history projection per line | consistent | 0 | E5 module+upstream resolve; strings 0/1 fn 1/1; batch probe no contrary evidence |
| 154 | mappers exec one-off params | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 155 | error constructors + debug/downcast/kind | true | 18 | explicit modelled/injected delta: debug rendering modelled |
| 156 | retained saved retention + source identity | true | 35 | explicit modelled/injected delta: ptr identity modelled |
| 157 | image dimensions + externalize/hydrate plans | true | 12 | explicit modelled/injected delta: store IO injected |
| 158 | permissions materialize path-uris guard | true | 20 | explicit modelled/injected delta: home-relative detection modelled |

#### codex_scan_registry_prompts_state (29: consistent 22, drift 0, true 6, blocked 1)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 159 | filename-norm standing scan | consistent | 0 | E4 filename scan clean (extractors=semantic, substring false hit) |
| 160 | sqlite config constructors + runtime db paths | true | 60 | E7 runtime db paths not created by occx binary |
| 161 | sqlite validate_log_dir conflicts | consistent | 0 | E5 module+upstream resolve; strings 33/39 fn 23/28; batch probe no contrary evidence |
| 162 | sqlite pool open plans | true | 60 | E7 no sqlite pools opened by occx binary |
| 163 | db telemetry record bodies | consistent | 0 | E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence |
| 164 | db telemetry error classification | consistent | 0 | E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence |
| 165 | process db telemetry install-once | consistent | 0 | E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence |
| 166 | rollout images standalone entry plans | true | 59 | E5 SQL bodies absent (0/14 strings); standalone plans only |
| 167 | protected link paths symlink chains | true | 10 | explicit modelled/injected delta: fs probes injected |
| 168 | metadata link paths + resolve denied path | true | 10 | explicit modelled/injected delta: fs probes injected |
| 169 | seatbelt allows_grant + denial spellings | blocked | 0 | delta=macOS-only upstream, modelled; needs host/live oracle not available in isolation |
| 170 | ambient metadata protection fallback | true | 10 | explicit modelled/injected delta: fs probes injected |
| 171 | executor context path validation | consistent | 0 | E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence |
| 172 | unreadable roots with context | consistent | 0 | E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence |
| 173 | approved command entries | consistent | 0 | E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence |
| 174 | path access matcher precedence | consistent | 0 | E5 module+upstream resolve; strings 1/1 fn 7/7; batch probe no contrary evidence |
| 175 | metadata write denial + allows reopening | consistent | 0 | E5 module+upstream resolve; strings 1/1 fn 7/7; batch probe no contrary evidence |
| 176 | prompts templates verbatim | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 177 | resolved model messages accessors | consistent | 0 | E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence |
| 178 | description prefix budget validation | consistent | 0 | E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence |
| 179 | guardian policy/classifier composition | consistent | 0 | E5 module+upstream resolve; strings 6/12 fn 2/2; batch probe no contrary evidence |
| 180 | guardian rejection rendering | consistent | 0 | E5 module+upstream resolve; strings 6/12 fn 2/2; batch probe no contrary evidence |
| 181 | realtime backend prompt preparation | consistent | 0 | E5 module+upstream resolve; strings 2/10 fn 1/1; batch probe no contrary evidence |
| 182 | review request resolution | consistent | 0 | E5 module+upstream resolve; strings 10/20 fn 3/3; batch probe no contrary evidence |
| 183 | without update-plan instructions | consistent | 0 | E5 module+upstream resolve; strings 10/11 fn 1/1; batch probe no contrary evidence |
| 184 | executed tool call metadata bytes | consistent | 0 | E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence |
| 185 | bound executed tool calls shedding | consistent | 0 | E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence |
| 186 | tool result sources/body bounds | consistent | 0 | E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence |
| 187 | mcp content block projection | consistent | 0 | E5 module+upstream resolve; strings 12/13 fn 2/2; batch probe no contrary evidence |

#### codex_scan_registry_message_families (28: consistent 23, drift 1, true 4, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 188 | filename-norm standing scan | consistent | 0 | E4 filename scan clean (extractors=semantic, substring false hit) |
| 189 | apps usage instructions bound | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 190 | collaboration mode resolution + templates | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 1/1; batch probe no contrary evidence |
| 191 | auto-review family resolution | consistent | 0 | E5 module+upstream resolve; strings 0/12 fn 2/2; batch probe no contrary evidence |
| 192 | guardian classifier family selection | consistent | 0 | E5 module+upstream resolve; strings 0/12 fn 2/2; batch probe no contrary evidence |
| 193 | incremental tool messages bounds | consistent | 0 | E5 module+upstream resolve; strings 7/8 fn 1/1; batch probe no contrary evidence |
| 194 | plugin generic wording validation | consistent | 0 | E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence |
| 195 | plugin selected templates validation | consistent | 0 | E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence |
| 196 | plugin recommendations intro | consistent | 0 | E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence |
| 197 | multi-agent role/mode resolution | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/2; batch probe no contrary evidence |
| 198 | multi-agent for-roles V3 gating | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 2/2; batch probe no contrary evidence |
| 199 | approval family resolution | consistent | 0 | E5 module+upstream resolve; strings 3/10 fn 1/1; batch probe no contrary evidence |
| 200 | permission family resolution | consistent | 0 | E5 module+upstream resolve; strings 3/10 fn 1/1; batch probe no contrary evidence |
| 201 | tool family selectors | consistent | 0 | E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence |
| 202 | multi-agent tool by-name selection | drift | 0 | E1/E4 model catalog: source 15 slugs vs oracle 11; occx lib has new slugs, debug models unwired |
| 203 | description prefix budget over maps | true | 10 | explicit modelled/injected delta: unicode trim modelled |
| 204 | permissions path byte budget | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 205 | permissions suppressed roots budget refund | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 206 | permissions sandbox section rendering | true | 11 | explicit modelled/injected delta: template parse modelled |
| 207 | permissions approval section selection | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 208 | permissions full-access never special case | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 209 | permissions catalog prefixes alongside approval | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 210 | granular approval categories | consistent | 0 | E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence |
| 211 | approved prefixes formatting limits | true | 43 | explicit modelled/injected delta: json quoting modelled |
| 212 | bounded heading validation | true | 10 | explicit modelled/injected delta: unicode control modelled |
| 213 | writable roots sentence rendering | consistent | 0 | E5 module+upstream resolve; strings 1/4 fn 0/0; batch probe no contrary evidence |
| 214 | denied reads presentation bounds | consistent | 0 | E5 module+upstream resolve; strings 1/6 fn 0/0; batch probe no contrary evidence |
| 215 | multi-agent composed role body + markers | consistent | 0 | E5 module+upstream resolve; strings 7/11 fn 4/6; batch probe no contrary evidence |

#### codex_scan_registry_policy_records (37: consistent 21, drift 0, true 16, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 216 | filename-norm standing scan | consistent | 0 | E4 filename scan clean (extractors=semantic, substring false hit) |
| 217 | sandbox permissions predicates | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 218 | entry legacy writable path | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 219 | grants root write entry form | true | 20 | explicit modelled/injected delta: same-target modelled |
| 220 | denied restrictions convention | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 221 | full disk write narrowing | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 222 | workspace write template | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 223 | workspace write metadata carveouts | true | 20 | explicit modelled/injected delta: fs probe injected |
| 224 | preserve deny restrictions | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 225 | read deny matcher constructors | true | 20 | explicit modelled/injected delta: glob modelled |
| 226 | local read write matchers | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 227 | additional roots widening | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 228 | legacy policy projection | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 229 | semantic equivalence signature | true | 20 | explicit modelled/injected delta: enforcement modelled |
| 230 | direct runtime enforcement need | true | 20 | explicit modelled/injected delta: fs probe injected |
| 231 | profile intersect read only | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 232 | profile legacy label template | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 233 | compatibility sandbox policy | true | 20 | explicit modelled/injected delta: temp grants modelled |
| 234 | profile snapshot binding | consistent | 0 | E5 module+upstream resolve; strings 0/1 fn 5/8; batch probe no contrary evidence |
| 235 | response item audio projection | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 236 | response item encrypted clearing | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 237 | response item identity | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 238 | passthrough clearing collapse | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 239 | create time stamping | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 240 | media label tags | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 241 | local image content items | true | 43 | explicit modelled/injected delta: decoder injected |
| 242 | call tool result payload | consistent | 0 | E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence |
| 243 | project cursor and list query | true | 63 | E5 SQL query bodies absent (7/58 strings) |
| 244 | project mutation decisions | true | 63 | E5 SQL mutation bodies absent |
| 245 | queue reorder and caps | true | 59 | E5 queue SQL absent (0/12 strings) |
| 246 | attachment validation cursors | true | 63 | E5 attachment SQL/fns absent (3/34, fn 0/5) |
| 247 | section ordering arithmetic | true | 59 | E5 section SQL absent (0/18, fn 0/4) |
| 248 | read state publish cas | true | 56 | E5 read-state CAS body absent (fn 0/3); E2 readStates missing |
| 249 | remote enrollment upsert | true | 61 | E5 remote enrollment SQL absent (3/35, fn 0/4) |
| 250 | rollout migration frontier | true | 60 | E5 migration frontier fns absent (fn 0/5) |
| 251 | external import history records | consistent | 0 | E5 module+upstream resolve; strings 5/7 fn 1/3; batch probe no contrary evidence |
| 252 | guardian feedback retention | true | 54 | E5 guardian feedback SQL absent (0/6) |

#### codex_scan_registry_thread_workers (39: consistent 24, drift 0, true 15, blocked 0)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 253 | filename-norm standing scan | consistent | 0 | E4 filename scan clean (extractors=semantic, substring false hit) |
| 254 | build turns from rollout items | true | 10 | explicit modelled/injected delta: uuid injected |
| 255 | builder snapshots positions | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 256 | change set accumulator | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 257 | collect changes item times | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 258 | user message turn routing | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 259 | agent message moderation id | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 260 | reasoning append merging | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 261 | materialized lifecycle gating | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 262 | legacy item times idless | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 263 | web search begin end | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 264 | exec command turn routing | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 265 | guardian assessment status | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 266 | patch and approval routing | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 267 | dynamic tool call lifecycle | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 268 | mcp tool call lifecycle | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 269 | image generation lifecycle | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 270 | collab spawn interaction | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 271 | collab wait terminal guard | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 272 | collab close resume activity | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 273 | review mode upsert | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 274 | error turn status gate | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 275 | turn aborted complete matching | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 276 | thread rollback renumber | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 277 | hook prompt response item | true | 17 | explicit modelled/injected delta: new id injected |
| 278 | turn item index threshold | consistent | 0 | E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence |
| 279 | goal replace insert budget | true | 59 | E5 goal SQL bodies absent (2/72 strings) |
| 280 | goal update arms | true | 59 | E5 goal SQL bodies absent (2/72) |
| 281 | goal accounting modes | true | 59 | E5 goal SQL bodies absent (2/72) |
| 282 | goal deferral snapshot | true | 59 | E5 goal SQL bodies absent (2/72) |
| 283 | log insert prune partitions | true | 66 | E5 log SQL bodies absent (7/133); E7 no logs db |
| 284 | log query filters | true | 66 | E5 log query SQL absent (7/133) |
| 285 | feedback logs assembly | true | 66 | E5 feedback log SQL absent (7/133) |
| 286 | thread paginated promotion | true | 114 | E5 thread SQL bodies largely absent (23/290, fn 17/39) |
| 287 | spawn edge graph queries | true | 114 | E5 spawn-edge SQL absent |
| 288 | thread upsert conflict arms | true | 114 | E5 thread upsert SQL absent |
| 289 | thread timestamp allocation | true | 114 | E5 thread timestamp SQL absent |
| 290 | thread delete strict order | true | 114 | E5 thread delete SQL absent |
| 291 | memory startup claim scan | true | 70 | E5 memory claim SQL absent (14/396) |

#### codex_scan_registry_census_precision (34: consistent 9, drift 11, true 10, blocked 4)

| # | surface | verdict | density | evidence |
|---|---|---|---|---|
| 292 | filename-norm standing scan | consistent | 0 | E4 filename scan clean (extractors=semantic, substring false hit) |
| 293 | owning crate census counts | true | 50 | E5 registry count mismatch: 326 entries vs claimed 325 (policy_records 37 vs 36) |
| 294 | residual verdict classification | true | 50 | E5 residual classification had all verdicts not-run before this pass |
| 295 | io error kind naming | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 296 | metadata facts symlink dir file | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 297 | try exists eloop drop | true | 20 | explicit modelled/injected delta: linux arm |
| 298 | prepare mounts exists filter | true | 100 | E5 host FS facts behind injected probes (16/158 strings); wiring #311 |
| 299 | read to string utf8 gate | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 300 | absolutize normalize path | blocked | 0 | delta=windows arm data; needs host/live oracle not available in isolation |
| 301 | maybe expand home directory | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 302 | from absolute path checked | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 303 | canonicalize preserving symlinks | true | 10 | explicit modelled/injected delta: round-14 helper delta |
| 304 | canonicalize existing preserving | consistent | 0 | E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence |
| 305 | normalize system aliases | blocked | 0 | delta=macos alias shape; needs host/live oracle not available in isolation |
| 306 | normalize effective absolute path | consistent | 0 | E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence |
| 307 | tmpdir slash tmp special facts | true | 60 | explicit modelled/injected delta: env injected |
| 308 | gitdir pointer host facts | true | 60 | explicit modelled/injected delta: log wording |
| 309 | default read only subpaths host | true | 100 | E5 host FS facts behind injected probes; wiring #311 |
| 310 | ambient nested project facts | true | 100 | E5 host FS facts behind injected probes; wiring #311 |
| 311 | host probe wiring | true | 50 | E5 host probe wiring explicitly not wired |
| 312 | missing prefix physical path host | consistent | 0 | E5 module+upstream resolve; strings 2/7 fn 4/4; batch probe no contrary evidence |
| 313 | service tier request values | drift | 0 | catalog content drift (source 15 vs oracle 11 slugs) |
| 314 | preset supports fast mode | drift | 0 | catalog content drift |
| 315 | info supports service tier flex | drift | 0 | catalog content drift |
| 316 | service tier for request | drift | 0 | catalog content drift |
| 317 | filter by auth | drift | 0 | catalog content drift |
| 318 | mark default picker visibility | drift | 0 | catalog content drift |
| 319 | skill catalog layout grouped | drift | 0 | catalog content drift |
| 320 | cost budget effective refresh | drift | 0 | catalog content drift |
| 321 | usable window saturating | drift | 0 | catalog drift + older-helper wrap delta |
| 322 | legacy base promotion | drift | 0 | catalog content drift |
| 323 | preset of model info | drift | 0 | catalog content drift |
| 324 | image decoding verdict | blocked | 0 | delta=host codec; needs host/live oracle not available in isolation |
| 325 | idna ryu zstd ts number verdicts | blocked | 0 | delta=version/byte deltas; needs host/live oracle not available in isolation |

## Differential fix round 1 (T2 protocol, 2026-12-24)

Static audit + fixes in protocol lib only; binary-unwired
verdicts (E1/E2/E3/E7 evidence) stay true-diff until the
integrator wires the lib into the binary and re-probes.
Verdict registry: 326 scan entries + 8 new findings = 334;
consistent 198 / version-drift 16 / true-diff 110 /
blocked-live 10 (was 172/16/128/10). 20 true-diffs flipped
to consistent, 8 new findings registered (6 fixed in-round,
2 remain true: ASCII String.trim at other Rust-trim sites;
plan renderer plain-? only, numbered ?N needs duplicated
binds).

Fixed:
- state SQL bodies (density 114 cluster): push_list_threads_
  query + push_thread_filters(_with_preview) +
  push_thread_order_and_limit exact (materialized included
  ids, descendants CTE, CROSS JOIN arms, indexed interactive
  source literals, preview/section/project/source/provider/
  cwd/search/anchor arms, unary-+ order-by-index), list_
  threads/by_parent/by_relation, find_thread_by_exact_title,
  list_thread_ids, spawn children/descendants with-status,
  allocate_thread_recency_at/updated_at (saturating),
  build_thread_metadata, upsert_thread_with_observed_
  metadata (+ spawn edge), delete_threads queue/goal/
  model-session statements wired. Goals/logs/rollout-
  migration/guardian-feedback SQL audited exact (scan
  string-presence was a false negative: plan-suffix names,
  line-continuation formatting).
- New findings fixed: runtime/model_ids.rs session aliases
  (lookup/get-or-assign steps/snapshot/initialize/delete +
  MemoryModelIdStore), audit.rs read-only rows, logs legacy
  feedback wrapper, memory_versions selection, rfc3339
  invalid civil dates, allocate overflow wrap.
- protocol serde: legacy duration default "0s" -> {secs:0,
  nanos:0} (std Duration), null/absent zero.
- rollout cursor: stored offset preserved and rendered
  (Z or +-HH:MM), civil-date validation.
- agent_path: full AgentPath validation/join/resolve/name
  with verbatim errors (was starts-with-/ approximation).
- turn metadata trim: Unicode Pattern_White_Space exact.
- approved prefixes audited exact (serde_json escape table).

Build: toolchain restored mid-round; dune build -j 2
occx/lib/protocol/codex_protocol.cma OK (separate build dir,
main _build locked by another track). occx/bin/main.exe cold
build in the separate dir exceeded ~8min and was stopped;
protocol lib sanity is the verified result.

## Differential fix round 2 (T2 protocol, pass 3 acceptance)

New module codex_binary_protocol_entry: direct-call surface for
integrator root wiring -- rollout recorder (writer lock, paginated
ordinal 0..n, session_meta first), turn_rollout_sequence/record_turn
(oracle exec order: task_started, initial items, world_state,
turn_context, thread_settings_applied, items+item_completed,
token_usage_record, token_count, task_complete),
state_databases_entry (init_all 6 runtime dbs),
thread_list_response_entry (data+readStates+nextCursor+
backwardsCursor, read-state plans executed), execute_state_plan,
write_export_tree_entry (generate-ts/json-schema fs contract),
login_status_entry (upstream wording/exit codes), host probe
defaults. Root wiring still pending (verdict #334).

Fixes: Codex_json.rust_trim (Pattern_White_Space) replacing ASCII
String.trim in event_payloads/items/live_projection/models (#328);
plan renderer SQLite ?NNN placeholder semantics (#331); scan
registry golden-suites module field resolves to real modules (#125).

Pass 3 verdicts: 336 total (334 + 2 new findings #334/#335);
consistent 212 (was 198), version-drift 16, true-diff 98
(was 110, net -12: 14 flips to consistent, 2 new true),
blocked-live 10. Flips: SQL-plan audit false positives
#166/#243-249/#291 (exact plans/executable SQL present, E5
string match missed formatting; binary wiring remains counted
in #8/#10/#46/#47), census #293/#294, trim #328, renderer #331,
delta arms #134 (pass3 probe: remoteControl/status/changed +
thread/list readStates emitted). Remaining true cluster is root
binary wiring of the entry surface plus modelled/injected
long tail (zstd/IDNA/Ryu/pydantic byte identity, platform arms).

## Differential fix round 3 (T2 protocol, pass 4 acceptance)

Pass 4 probes (isolated CODEX_HOME, mock SSE on 127.0.0.1,
dummy env key, oracle 0.164.0-alpha.9 same mock): login
status exact (Not logged in, exit 1); app-server
initialize + thread/list (data/readStates/cursors),
model/list still empty, config/read 97 keys + origins;
exec --json one turn: request input 1 vs oracle 4,
tools 5 vs 9, client_metadata + reasoning present;
rollout ordinals 0..8 with writer-lock sidecar, missing
initial developer items / world_state /
thread_settings_applied / item_completed (root passes
None); binary creates all 6 state dbs (state_5 64
migrations, thread_history 11, logs/goals/memories/
queue 2 each; oracle 61/8 is version drift);
generate-ts 327 files (492 experimental) vs source
851, generate-json-schema 333 (498 experimental) vs
335. New findings: threads table empty and thread/list
data [] after a completed exec turn (nothing projected
the rollout into state), thread_history turns/items
empty vs oracle 1 turn, bytes_to_string_smart
chardetng/encoding_rs detection untranscribed,
String.trim residual at user-text sites.

Fixes (protocol lib only): recorder now reconciles its
rollout into the state db on create / record_turn /
close (same metadata fold + upsert/steal guard as
apply_rollout_items, warn-and-continue like upstream;
resume recovers CODEX_HOME from the sessions layout);
Codex_json.utf8_lossy exact String::from_utf8_lossy
maximal-subpart replacement, wired into event mapping
outputDelta, path_uri, exec_output fallback;
Codex_json.rust_trim (Pattern_White_Space) at state_db
extract/preview, persistence link_id blank check,
thread-list goal objective, protocol_types session
source / country code, error-wording sites. Audits:
is_prompt set, Families.trim White_Space set and
contains_control Cc ranges are already exact.

Pass 4 verdicts: 340 total (336 + 4 new findings
#336-#339); consistent 226 (was 212), version-drift
16, true-diff 88 (was 98: 12 flips to consistent,
2 new true), blocked-live 10. Flips: state dbs/logs/
runtime/sections (#10/#11/#46/#47/#160/#162), recorder
lock+ordinal (#61), login (#98), utf8-lossy arms
(#136), is_prompt/trim/control audits
(#152/#203/#212). Remaining true cluster: request
assembly input/tools (#4/#5/#39/#42/#58), rollout
sequence inputs (#7), app-server model/list +
notifications (#133/#135/#138/#149-151), generate
tree completeness (#12-14/#335), thread_history
projection (#338), host-probe root wiring
(#298/#307-311), modelled-byte long tail
(zstd/IDNA/Ryu/pydantic/chardet).

## Differential fix round 4 (T2 protocol, pass 5 acceptance)

Pass 5 probes (existing binary, isolated CODEX_HOME):
model/list now serves 12 picker models in priority order
with a single default, includeHidden/limit/cursor
pagination and exact invalid-cursor wording, v2 Model keys
exact (oracle model/list silent, online refresh);
generate-ts 994 files vs source stable 851 (93 missing,
236 extra), generate-json-schema 333 vs 335 (3 missing,
3 renamed). Protocol selfcheck 87 checks pass.

Fixes (protocol lib only):
- ModelPreset restored available_access_programs +
  multi_agent_version (type, codecs with upstream serde
  skip rules, From<ModelInfo>); new
  codex_model_catalog_entry: build_available_models
  (stable priority sort, auth filter, default marking,
  catalog-order override), supported_models/model_from_
  preset v2 wire, list_models pagination with verbatim
  invalid-request wording. Entry re-exported from
  codex_binary_protocol_entry.
- New codex_thread_history_projection: materialization
  scan (complete durable lines, ordinal gap/duplicate/
  missing/unknown-line handling, fallback timestamp rule)
  + apply_projection/apply_change_set SQL verbatim
  (thread_turns/thread_items/thread_realtime_items,
  first-user/final-agent summary updates, checkpoint with
  items_revision) + delete_thread. Recorder projects into
  thread_history on create/record_turn/close beside the
  state-db fold, warn-and-continue. Selfcheck: completed
  turn row, userMessage item row, checkpoint ordinal,
  replay no-op.
- bytes_to_string_smart: new codex_legacy_encoding_tables
  (WHATWG single-byte indexes, -1 = decode-error slot) +
  codex_legacy_encoding_detection (windows-1252 punct
  coercion and error-to-lossy fallback verbatim, BOM
  sniffing, multibyte validity + decoded-script scoring,
  iconv child for Shift_JIS/EUC-JP/ISO-2022-JP/GBK/
  GB18030/Big5/EUC-KR/UTF-16). Upstream exec_output tests
  (CP1251/CP866/smart punctuation/Latin-1/invalid lossy)
  + GBK/Shift_JIS selfcheck pass; chardetng trained-table
  identity not claimed.
- Builder id defaults mint Uuid::now_v7 (build_turns_
  default/builder_new_default); try_exists ELOOP and
  canonicalize-preserving-symlinks audited exact.

Pass 5 verdicts: 343 total (340 + 3 new findings
#340-#342); consistent 231 (was 226), version-drift 16,
true-diff 86 (was 88: 4 flips to consistent, 2 new true),
blocked-live 10. Density drops: model/list #133 61->25,
thread_history #338 40->15, chardet #337 20->10, entry
wiring #334 35->25. Remaining true cluster: request
assembly input/tools (#4/#5/#39/#42/#58, core/root),
live projection notifications (#135/#149-151), generate
tree split/embedding (#12-14/#335/#341), host-probe root
wiring (#298/#307-311), modelled-byte long tail
(zstd/IDNA/Ryu/pydantic/chardet detector).

## Differential fix round 5 (T2 protocol, pass 6 acceptance)

Pass 6 probes (existing binary at head 3bec1ed1, isolated
CODEX_HOME under /tmp/pass6-protocol, mock SSE oracle
18301 / occx 18302, dummy env key): exec request input 1
vs oracle 4, tools 6 vs 9 (goals namespace = source shape,
oracle flattened, drift #344), no item_0 metadata error
item, user message id absent, client_metadata key set
differs (#343); rollout 9 lines vs oracle 14 (missing
initial developer items / world_state /
thread_settings_applied / item_completed); state dbs all
6 created, threads row projected but title/preview/
first_user_message empty and thread/list data [];
thread_history 0 turns/items vs oracle 1/2; app-server
model/list 12 picker / 15 includeHidden, priority order,
single default, limit 0 -> 1, cursor bounds and invalid
wording exact; config/read 109 keys + origins;
generate-ts 994 vs source stable 851 (93 missing, 236
extra), --experimental identical 994 (#346);
generate-json-schema 333 vs 335 (5 missing incl.
DynamicToolCallResponse, 3 renamed), --experimental 498.

Root cause found for the empty preview / thread_history /
payload cluster: TurnItem wire tags are PascalCase variant
names (serde tag="type", no rename_all) and TurnStarted/
TurnComplete wire names are task_started/task_complete
(turn_* are aliases only), but protocol consumers matched
snake_case item tags and turn_* event names -- the fix
round 4 selfcheck fixture used the same invented snake
shape, so it passed. Fixes (protocol lib only):
- codex_app_server_event_mapping: PascalCase ->
  camelCase payload tags, all projection arms
  (AgentMessage text, Reasoning, CommandExecution,
  DynamicToolCall, Collab, FileChange, Mcp, review mode,
  ImageGeneration, Extension), item_started AgentMessage
  clearing; unknown TurnItem tag raises
  Unsupported_item_event (typed-decode rejection, #342).
- codex_state_db fold + rollout_item_affects_thread_
  metadata and codex_rollout_thread_list event_msg_preview:
  UserMessage/FunctionCallOutput; legacy media arrays
  derived from UserInput content parts
  (image/localImage/audio/localAudio) as
  as_legacy_user_message_event does.
- codex_live_thread_projection project_rollout_line:
  task_started/task_complete (+ turn_* aliases); unknown
  item tag contributes an empty change set.
- codex_thread_history_builder: task_* dispatch,
  materialized lifecycle + has_idless_legacy_copy
  PascalCase sets.
- codex_rollout_persistence_policy: task_started/
  task_complete in the durable set.
- codex_json float: Ryu pretty rendering copy-style from
  codex_export_goldens_number_rendering (plain decimal
  for -4 <= e < 16, else d[.ddd]e<e>; was %g e+21/1e-07).
- codex_binary_protocol_entry: stable_json_schema_tree_
  entry (all 335 embedded stable documents, serde_json
  pretty, per-file byte length = source doc_raw_bytes)
  and stable_typescript_paths_entry (849 registry types
  + index.ts + v2/index.ts = 851) for root/appserver to
  write on default generate runs; --experimental keeps
  the generator tree.
- Selfcheck fixture corrected to real wire shape; new
  checks: agentMessage payload, unknown-tag rejection,
  projection empty change, stable trees, state fold
  title/preview, Ryu vectors. 94 checks pass; dune build
  of protocol selfcheck exe OK (separate build dir under
  ~/.cache, /tmp tmpfs filled mid-round).

Pass 6 verdicts: 347 total (343 + 4 new findings
#343-#346); consistent 232 (was 231), version-drift 17
(was 16), true-diff 88 (was 86: 1 flip #342, 3 new true),
blocked-live 10. Density drops: #135 61->35, #138
56->30, #149-151 50->30, #338 15->8, #8 25->15, #133
25->15, generate #12/#13/#14/#335/#341 -> 20/10/20/15/15,
#18 10->5, #4 55->50, #42 40->35. Remaining true
cluster: request assembly input/tools + client_metadata
(#4/#5/#39/#42/#58/#343, core/root), rollout sequence
inputs (#7), live notifications root wiring
(#135/#149-151), generate split consumption
(#12-14/#335/#341/#346), host-probe root wiring
(#298/#307-311), modelled-byte long tail
(zstd/IDNA/pydantic/chardet detector).

Root supply pending flip (protocol entry ready, root
rebuild + wiring decides): recorder thread-history
projection + state fold preview (thread/list data,
thread_history turns/items), stable generate trees
(default generate-ts/json-schema counts), host probes
(Entry.host_fs_probe/host_metadata_probe), model/list
(already wired), thread_item_payload conversion for
item started/completed notifications.

## Differential fix round 6 (T2 protocol, pass 7 acceptance)

Pass 7 probes (existing binary at head a0fd191e, isolated
CODEX_HOME under ~/.cache/pass7-protocol, mock SSE oracle
18401 / occx 18402, dummy env key): exec request input 1
vs oracle 4 (developer base+skills, user
environment_context, user prompt), tools 6 vs 9 (goals
namespace = source shape, oracle flattened, drift #344;
request_user_input absent), client_metadata = oracle key
set + originator extra (#343 narrowed); rollout 9 lines
vs oracle 14 (missing initial developer/user-context
items, world_state, thread_settings_applied,
item_completed x2; legacy agent_message persisted
instead); threads row title/preview/first_user_message
empty, model null, approval on-request vs oracle
never/gpt-mock (#345), thread/list data [] even with all
sourceKinds (oracle 1, preview "say hello", readStates
firstUnread {type:turn,turnId}); thread_history 1 turn /
0 items vs oracle 1/2; model/list 12 vs oracle 8 (catalog
drift); config/read 109 keys; generate-ts 994 default and
--experimental (stable 851 / experimental 1041),
generate-json-schema 333/498 (stable 335 / experimental
501).

Root causes fixed in protocol lib only:
- Recorder never applied the persistence policy and core
  item_completed events were never synthesized: paginated
  rollouts persisted the legacy agent_message event and
  no UserMessage/AgentMessage completions, so the state
  fold (extract.rs sets title/preview only from
  item_completed) and thread_history items stayed empty.
  Entry recorder now stores history mode + thread id
  (resume derives both + provider from session_meta),
  every record passes persisted_rollout_item (dropped
  items consume no ordinal, projected forms written),
  and record_turn synthesizes missing completions in
  oracle order (prompt response, item_completed
  UserMessage, item_completed AgentMessage, assistant
  response), moving prompt items out of the initial
  block and minting msg_ ids when absent. Legacy
  recorders keep legacy events; explicit completions are
  never duplicated.
- Generate supply was paths-only for TS and stable-only
  for JSON: the precomputed stable/experimental archives
  are now embedded verbatim (new
  codex_precomputed_stable_archive 186,613 bytes +
  codex_precomputed_experimental_archive 201,075 bytes,
  base64 chunks, sha256 registered, each <=2,000 lines)
  and decoded in the entry (zstd CLI child, upstream
  load_exports error contexts) into stable TS 851 /
  JSON 335 / internal 1 and experimental TS 1041 /
  JSON 501 trees, with generate_ts/json/internal entries
  implementing the precomputed_exports.rs write contract
  (validated paths + verbatim error, index/header rules,
  prettier invocation, trailing-whitespace trim).
- thread_read_states_entry emitted a firstUnreadTurn
  string field; source/oracle wire shape is firstUnread
  null | {type:"threadStart"} | {type:"turn",turnId}
  plus revision (new finding #347, fixed).
- Host-probe supply composed in the entry: tmpdir/
  slash-tmp resolution, prepared-entry kept filter,
  default read-only subpaths, ambient nested projects /
  retention, gitdir effective path (#298/#307-311
  density down; sandbox/root consumption pending).

Pass 7 verdicts: 348 total (347 + 1 new finding #347);
consistent 233 (was 232), version-drift 17, true-diff 88,
blocked-live 10. Density drops: #307/#308 60->35,
#298/#309/#310 50->35, #4 50->45, #5 45->40, #135 35->25,
#7/#138 30->20, #149-151 30->25, #311 30->20, #0 30->25,
#12/#35/#334/#343 ->10/15/15/15, #8/#13/#14/#335/#341/
#346/#338 ->10/5/5/5/5/5/5. Remaining true cluster:
request assembly input/tools (#4/#5/#39/#42/#58, core/
provider), rollout initial/world/settings inputs (#7),
live notifications root wiring (#135/#149-151), generate
consumption (#12-14/#335/#341/#346), host-probe
consumption (#298/#307-311), modelled-byte long tail
(zstd/IDNA/pydantic/chardet detector).

Root supply pending flip (protocol entry ready, root
rebuild + wiring decides): recorder synthesis/policy
(rollout item_completed, preview/title, thread_history
items), archive generate entries (default/experimental
TS+JSON counts and contents), readStates shape, host
fact entries, model/list (already wired).

## Differential fix round 7 (T2 protocol, pass 8 acceptance)

Pass 8 probes (binary rebuilt in ~/.cache/pass8-protocol-
build at baseline 02c9c30f + this round's protocol supply
+ parallel tracks' in-progress fix7 edits, isolated
CODEX_HOME under ~/.cache/pass8-protocol, mock SSE oracle
18501 / occx 18502, dummy env key): exec request input 1
vs oracle 4 (developer skills/permissions, user
environment_context, user prompt), tools 6 vs 9
(request_user_input absent; goals namespace = source
shape, oracle flattened, drift #344), client_metadata =
oracle key set + originator (source
responses_metadata.rs includes originator, oracle
predates it: #343 reclassified version-drift); rollout
10 lines vs oracle 14 (was 9: item_completed
UserMessage/AgentMessage, prompt msg id + user.text
kinds/provenance, assistant unknown kinds,
runtime_workspace_roots now present; missing initial
developer/user-context items, world_state,
thread_settings_applied; session_meta still lacks
thread_source/context_window, new #349); threads row
title/preview/first_user_message "say hello" (was
empty), model null, approval on-request vs oracle
never/gpt-mock, thread_source null, history.jsonl still
written (#345); thread_history 1 turn / 2 items
(userMessage, agentMessage) = oracle (#338 flips
consistent); thread/list data [] + readStates {} in all
param shapes despite projected preview (appserver
consumption); model/list 12 picker / 15 includeHidden
vs oracle 8/11 (catalog drift), single default;
config/read 109 keys, origins 6 = oracle origins
(oracle 106 keys, source-newer); generate-ts 805
default / 1054 experimental (stable 851 / exp 1041),
generate-json-schema 333/498 (stable 335 / exp 501),
generate-internal-json-schema exits 1 not-implemented
(new #348).

Fixes (protocol lib only, codex_binary_protocol_entry +
selfcheck): recorder passthrough stamping (prompt
user.text/image/audio kinds + user provenance +
create_time + msg id, assistant unknown kinds, initial
items turn_id/create_time/id, absent fields only);
session_meta runtime_workspace_roots default [cwd];
thread_settings_applied synthesis from turn_context
when the effective permission profile is supplied
(explicit thread_settings_applied_entry, snapshot
fields 1:1 protocol.rs); initial_input_items_entry
(developer sections + environment_context + prompt
item shapes/kinds/provenance for provider/root texts);
live notification supply (live_notification_entry +
projection observe/retention/cap entries, unsupported
event as Error); rollout list/find filesystem entries
(thread_list_filesystem_entry traverse pagination +
filters on the real sessions tree,
find_thread_path_filesystem_entry active+archived);
generate default-options entries (indices+headers+
prettier defaults, stable/experimental/internal).
Selfcheck 109 checks pass (new: initial input kinds,
live delta accumulation, command cap, retention
eviction, unsupported event, settings snapshot, list/
find filesystem, generate default 851); protocol
selfcheck + main binary build OK (separate build dir;
first full build timed out at 600s under parallel-track
CPU contention, incremental rebuild completed).

Pass 8 verdicts: 350 total (348 + 2 new findings
#348/#349); consistent 234 (was 233, flip #338),
version-drift 18 (was 17, #343 true->drift), true-diff
88 (2 flips out, 2 new in), blocked-live 10. Density
drops: #4/#39 45->40, #5 40->30, #0 25->20,
#135/#149-151 25->15, #3/#7 20->15, #138 20->10,
#146/#147 20->10, #133/#334 15->10, #8 10->5, #12
10->8. Remaining true cluster: request assembly
input/tools (#4/#39/#42/#58, provider/tools/root
consumption of initial-input supply), rollout initial/
world/settings inputs (#7/#349), live notifications
root wiring (#135/#149-151), generate consumption
(#12-14/#335/#341/#346/#348), thread/list consumption
(#8/#138), host-probe consumption (#298/#307-311),
modelled-byte long tail (zstd/IDNA/pydantic/chardet
detector, image decoder #241).

Root supply pending flip (protocol entry ready, root/
appserver/provider rebuild + wiring decides):
initial_input_items_entry (request input 4 + rollout
initial block), thread_settings_applied_entry /
recorder synthesis (needs turn_context permission
profile from root), live notification/projection
entries (item/started|completed|delta + retention),
thread_list/find filesystem entries (thread/list data
+ readStates), generate default entries (TS 851/1041,
JSON 335/501, internal 1 counts+contents), host fact
entries, model/list (already wired).

## Differential fix round 8 (T2 protocol, pass 9 acceptance)

Pass 9 probes (binary rebuilt in ~/.cache/occx-build-
protocol-r8 at baseline 901db8ff + this round's protocol
supply + parallel tracks' in-progress fix8 edits;
isolated CODEX_HOME under ~/.cache/pass9-protocol, mock
SSE oracle 18601 / occx 18602, dummy env key; /tmp is a
512M tmpfs and filled under parallel builds, so the
independent build dir lives under ~/.cache): exec
request input 2 vs oracle 4 (was 1: base-instructions
developer item landed provider-side; skills/permissions
developer + environment_context still absent, message
ids absent), tools 6 vs 9 (request_user_input absent;
goals namespace = source shape, drift #344),
client_metadata = oracle key set + originator (drift
#343); rollout 10 lines vs oracle 14 (session_meta now
thread_source user + context_window {window_id uuidv7}
= oracle, #349 flips consistent; turn_context gains
disabled_plugin_ids [] + approvals_reviewer user +
collaboration_mode default; missing initial developer/
user-context items, world_state, thread_settings_
applied, permission_profile/active/multi_agent/
realtime/summary root inputs; session_meta
base_instructions null vs oracle {text}, new #350);
threads row title/preview/thread_source user (was
null), model null, approval on-request vs oracle
never/gpt-mock, history.jsonl still written (#345);
thread_history 1 turn / 2 items = oracle; thread/list
data [] + readStates {} despite projected preview
(appserver consumption); model/list 12 picker / 15
includeHidden vs oracle 8/11 (catalog drift), single
default; config/read 109 keys, origins 6 = oracle
origins (oracle 106 keys, source-newer); generate-ts
805 default / 1054 experimental (stable 851 / exp
1041), generate-json-schema 333/498 (stable 335 / exp
501), generate-internal-json-schema exits 1
not-implemented (#348).

Fixes (protocol lib only): recorder_create session_meta
defaults (thread_source derived from source/parent:
subagent/memory_consolidation/guardian_review/user,
context_window uuidv7 minted, absent fields only) +
?base_instructions_text supply for #350;
synthesize_turn_inputs turn_context absent-field
defaults (approvals_reviewer user, disabled_plugin_ids
[], collaboration_mode default with model/effort,
legacy sandbox_policy normalized to permission_profile)
and thread_settings_applied synthesis from legacy-
policy contexts; new codex_image_prompt_loader
executable core (guess_format magic table, header
dimensions PNG/JPEG/GIF/WebP/BMP, EXIF orientation
swap, structural validation, preserve-source-bytes
byte-identical data URL for PNG/JPEG/WebP within
2048/original, data-URL parse/caps, patch-budget
dimension math, upstream error shapes/wording) with
load_image_for_prompt_entry / local_image_items_entry /
image_dimensions_entry supply (pixel decode, Triangle
resize, re-encode remain the modelled residual, surfaced
as the decode-error placeholder, never fabricated);
developer-section kind/provenance supply
(skills_instructions_section host_skills.instructions/
skills, permissions_instructions_section
permissions.instructions/harness) +
environment_context_text_entry renderer (exact oracle
shape). Selfcheck 114 checks pass (new: meta defaults,
legacy settings synthesis, image PNG preserve +
JPEG/GIF dimensions + unsupported mime, environment
text + section kinds); protocol selfcheck + main binary
build OK (separate build dir under ~/.cache).

Pass 9 verdicts: 351 total (350 + 1 new finding #350);
consistent 235 (was 234, flip #349), version-drift 18,
true-diff 88 (1 flip out, 1 new in), blocked-live 10.
Density drops: #241 43->18, #4 40->35, #5 30->25, #137
21->12, #0 20->18, #157 12->8, #7 15->12, #345 15->10,
#334 10->8. Remaining true cluster: request assembly
input/tools (#4/#39/#42/#58, provider/tools/root
consumption of initial-input/section/environment
supply), rollout initial/world/settings inputs
(#7/#350), live notifications root wiring
(#135/#149-151), generate consumption
(#12-14/#335/#341/#346/#348), thread/list consumption
(#8/#138), host-probe consumption (#298/#307-311),
modelled-byte long tail (image pixel codec #241,
zstd/IDNA/pydantic/chardet detector).

Root supply pending flip (protocol entry ready, root/
appserver/provider rebuild + wiring decides):
initial_input_items_entry + section/environment supply
(request input 4 + rollout initial block),
recorder_create ?base_instructions_text (#350),
thread_settings_applied synthesis (needs turn_context
permission_profile or legacy sandbox_policy from root),
live notification/projection entries, thread_list/find
filesystem entries, generate default entries, host fact
entries, image loader entries (view_image/local image
attach), model/list (already wired).

## Differential fix round 9 (T2 protocol, pass 10 acceptance)

Pass 10 probes (binary rebuilt in ~/.cache/occx-build-
protocol-r9 at baseline 30d23212 + this round's protocol
fixes + parallel tracks' in-progress fix9 edits; isolated
CODEX_HOME under ~/.cache/pass10-protocol, mock SSE oracle
18701 / occx 18702, dummy env key): exec request input 4 = oracle 4 (was 2: initial-input
consumption landed provider-side in fix9; message ids
still absent), tools 6 vs 9 (request_user_input absent;
goals namespace = source shape, drift #344),
client_metadata = oracle key set + originator (drift
#343); rollout 10 vs oracle 14 (task_started
turn_attribution now synthesized, trigger null vs
oracle exec, model_context_window null vs 258400, new
#351; token_usage_record model key source-newer, new
drift #352; missing initial developer/user-context
items, world_state, thread_settings_applied;
session_meta base_instructions still null, #350);
threads row title/preview/thread_source user, model
null, approval on-request vs oracle never/gpt-mock,
history.jsonl still written (#345); thread_history
1 turn / 2 items = oracle; thread/list data [] +
readStates {} (appserver consumption); model/list 12
picker / 15 includeHidden vs oracle 8/11 (catalog
drift), single default; config/read 109 keys, origins
6 = oracle origins (oracle 106 keys, source-newer);
generate-ts 805/1054, generate-json-schema 333/498,
generate-internal-json-schema exits 1 (#348); login
status Not logged in exit 1 = oracle. Main relink
after the last protocol edits was blocked by parallel
cli/tui in-progress syntax/type errors (not protocol);
the probed binary carries this round's entry/glob/url/
item-builder fixes, and protocol selfcheck was rebuilt
and rerun after every edit.

Fixes (protocol lib only):
- globset matcher exact (auxiliary_types): {a,b}
  alternates (nested, empty/unclosed = build error),
  backslash escapes, POSIX classes, codepoint-wise
  ?/classes, unclosed class literal, ** component rule
  (a**b is component stars), reversed-range invalid.
  Deny-read glob semantics now match build_read_deny_
  glob options (literal_separator, allow_unclosed_
  class, POSIX backslash escape).
- item_builders: shlex crate quoting (double-quote
  fallback for single-quote tokens; previous backslash-
  single-quote spelling was wrong), CommandAction Read
  via transcribed PathUri::join (dropped on failure),
  convert_patch_changes qualify via RegisteredPath::
  resolve_uri (env:// form, directory-spelling/owner/
  link-target rejection) with Path component sort,
  display_paths env:// owner inheritance + local exact
  shortening + strip_prefix/debug-quote semantics,
  guardian from_core_with_cwd AbsolutePathBuf join.
- turn-metadata MCP extractors: WHATWG web_url gate
  and normalization (C0 trim, tab/LF/CR removal,
  backslash slash, missing-slash authority, last-@
  userinfo with empty-username pass, port validation,
  IPv4 number forms, IPv6 compression, IDNA host via
  transcribed domain_to_ascii_checked, dot-segment
  path + percent-encode sets); display() credentials/
  data scan on the same rules.
- rollout persistence: legacy Extension keep kind
  corrected to clock.sleep (ext/items envelope).
- rollout thread list: paths_match_after_normalization
  canonicalize + Path-equality fallback (was lexical
  .. resolution, missed symlink equality).
- Supply: client_metadata_entry (responses_metadata
  key set/order), world_state_item_entry (empty-section
  defaults + BTreeMap key order), recorder
  turn_attribution synthesis, new
  codex_request_user_input_tool_spec (message_user
  namespace spec + description/unavailable builders).
- Audit flips: utils/string (#53) and json-equality
  (#54) bodies exact, upstream vectors in selfcheck.
  Selfcheck 121 checks pass.

Pass 10 verdicts: 354 total (351 + 3 new findings
#351-#353); consistent 245 (was 235, 10 flips:
#53/#54/#80/#81/#85/#117/#126/#127/#128/#132),
version-drift 20 (was 18, new #352 token_usage model
key + #353 request_user_input namespace, both source-
newer vs oracle), true-diff 79 (was 88: 10 flips out,
1 new #351 task_started attribution/context window),
blocked-live 10. Density drops: #39 40->30, #4/#42/#58
35->30, #5 25->22, #2 21->14, #142/#225 20->8, #7
12->8, #206 11->5, #86 10->6, #334 8->6. Remaining
true cluster: host-probe consumption (#298/#307-311,
35 each) + retained ptr identity (#156), request
assembly/tools consumption (#4/#39/#42/#58), rollout
initial/world/settings live inputs (#7/#350/#351),
live notifications root wiring (#135/#149-151),
generate consumption (#12-14/#335/#341/#346/#348),
thread/list consumption (#8/#138), modelled-byte long
tail (image pixel codec #241, zstd/IDNA/pydantic/
chardet detector).

Root supply pending flip (protocol entry ready, root/
appserver/provider rebuild + wiring decides):
initial_input_items_entry + section/environment supply,
client_metadata_entry, world_state_item_entry,
request_user_input tool spec, recorder_create
?base_instructions_text (#350), thread_settings_
applied synthesis, live notification/projection
entries, thread_list/find filesystem entries, generate
default entries, host fact entries, image loader
entries, model/list (already wired).

## Differential fix round 10 (T2 protocol, pass 11 acceptance)

Pass 11 probes (occx binary from the parallel cli track
build at fc540bd5 + in-progress fix10 edits, main relink
in this line's build dir failed under parallel-track
contention with truncated link errors in other tracks'
libraries; protocol selfcheck rebuilt and rerun after
every edit; isolated CODEX_HOME under
~/.cache/pass11-protocol, mock SSE oracle 18801 / occx
18802, dummy env key): exec request input 4 = oracle 4
(message ids still absent), tools 6 vs 9
(request_user_input absent; goals namespace = source
shape, drift #344), client_metadata = oracle key set +
originator (drift #343); rollout 10 vs oracle 14
(initial developer/user-context items, world_state,
thread_settings_applied still missing; session_meta
base_instructions null #350, task_started trigger null /
model_context_window null #351); threads row
title/preview/thread_source user, model null, approval
on-request vs oracle never/gpt-mock, history.jsonl still
written (#345); thread_history 1 turn / 2 items =
oracle; thread/list data [] + readStates {} vs oracle
1 row with readStates (appserver consumption);
model/list 12 picker / 15 includeHidden vs oracle 8/11
(catalog drift), single default; config/read 109 keys,
origins 6 = oracle origins (oracle 106 keys,
source-newer); generate-ts 810/1059 (was 805/1054,
appserver in-progress), generate-json-schema 333/498,
generate-internal-json-schema exits 1 (#348); login
status Not logged in exit 1 = oracle.

Fixes (protocol lib only):
- Deep-scan new finding #354: project-roots glob prefix
  was ":project_roots/" (auxiliary types) and
  ":workspace_roots/" (census audit) vs source
  "codex-project-roots://" -- upstream deny globs never
  materialized or intersected. Fixed verbatim. The
  sandbox track carries its own materialize copy with
  the stale spelling; registered for that line, not
  edited here.
- Materialize exact: new codex_permissions_
  materialization module (split to keep auxiliary types
  under 2000 lines) with try-materialize decision core
  (glob-prefix arm, home-relative deny clear-all under
  root convention, scoped-path rejection of absolute/
  traversal/dot/windows-colon subpaths, glob-directory
  validation, deny-root fallback for non-write,
  clear-all for unresolvable write); enforcement
  with-materialized now clears on failure as upstream;
  census JSON form delegates to the typed policy
  (clear-all shape was {"type":"restricted"} vs the
  canonical {"kind":"restricted"}).
- Share-target/grants exact: glob-pattern equality,
  inherited-metadata never shares, slash-tmp fold,
  convention gate (env:// infers none), grants_root_
  write host arm (MXC drive note).
- Gitdir pointer absolutize in the probe form
  (../ segments and ~/ expansion; host form already
  exact via from_absolute_path).
- Error Debug: derived rendering exact for unit,
  string-tuple, message-struct and simple nested
  records; foreign-error payloads remain modelled.
- Supply: new codex_request_input_assembly
  stamp_request_input_ids_entry (msg_<uuidv7> on
  id-less message items, order/ids preserved) for the
  request-input id gap.
- Audit flip: retained saved/source (#156) bodies
  exact, upstream vectors in selfcheck.
Selfcheck 127 checks pass (6 new: materialize exact,
share-target/grants, gitdir absolutize, retained
saved/source, error debug, request input ids).

Pass 11 verdicts: 355 total (354 + 1 new finding
#354); consistent 247 (was 245, flip #156 + new #354),
version-drift 20, true-diff 78 (was 79, 1 flip out),
blocked-live 10. Density drops: #156 35->0 (flip),
#219/#158 20->8, #223 20->10, #155 18->8, #229/#230
20->15, #233 20->12, #308/#309 35->25, #311 35->30,
#4 30->25, #5 22->18, #2 14->10. Remaining true
cluster: host-probe consumption (#298/#307/#310 35,
#311 30, #308/#309 25), request tools consumption
(#39/#42/#58 30, #4 25), zstd modelled bytes (#9 28),
rollout initial/world/settings live inputs
(#7/#350/#351), live notifications root wiring
(#135/#149-151), generate consumption
(#12-14/#335/#341/#346/#348), thread/list consumption
(#8/#138), modelled-byte long tail (image pixel codec
#241, zstd/IDNA/pydantic/chardet detector).

Root supply pending flip (protocol entry ready, root/
appserver/provider rebuild + wiring decides):
stamp_request_input_ids_entry, initial_input_items_
entry + section/environment supply, client_metadata_
entry, world_state_item_entry, request_user_input tool
spec, recorder_create ?base_instructions_text (#350),
thread_settings_applied synthesis, live notification/
projection entries, thread_list/find filesystem
entries, generate default entries, host fact entries,
image loader entries, model/list (already wired).

## Differential fix round 11 (T2 protocol, pass 12 acceptance)

Pass 12 probes (binary rebuilt in ~/.cache/occx-build-
protocol-r11 at baseline 9d95a25a + this round's protocol
fixes + parallel tracks' in-progress fix11 edits; /tmp
tmpfs was full under parallel builds so TMPDIR and the
build dir live under ~/.cache//dev/shm, isolated
CODEX_HOME under ~/.cache/pass12-protocol, mock SSE
oracle 18901 / occx 18902, dummy env key): exec request
input 4 = oracle 4 (message ids still absent), tools 6
vs 9 (request_user_input absent; goals namespace =
source shape, drift #344), client_metadata = oracle key
set + originator (drift #343); rollout 10 vs oracle 14
(initial developer/user-context items, world_state,
thread_settings_applied still missing; session_meta
base_instructions null #350, task_started trigger null /
model_context_window null #351, turn_context missing
permission_profile/active/multi_agent/realtime/summary
root inputs); threads row title/preview/thread_source
user, model null, approval on-request vs oracle
never/gpt-mock, history.jsonl still written (#345);
thread_history 1 turn / 2 items = oracle; thread/list
data [] + readStates {} vs oracle 1 row with readStates
(appserver consumption); model/list 12 picker / 15
includeHidden vs oracle 8/11 (catalog drift), single
default; config/read 109 keys, origins 6 = oracle
origins (oracle 106 keys, source-newer); generate-ts
810/1059, generate-json-schema 333/498,
generate-internal-json-schema exits 1 (#348); login
status Not logged in exit 1 = oracle. No new findings;
pass 12 numbers are identical to pass 11, so remaining
gaps are consumption, not protocol bodies.

Fixes (protocol lib only):
- Request assembly one-call supply:
  assemble_request_tools_entry (request_user_input
  namespace spec appended in core-utility position when
  enabled and absent flat or namespaced, never
  duplicated, disabled untouched),
  request_tool_names_entry (flattened namespace.name),
  assemble_request_entry (id-stamped input + assembled
  tools in one call, #4/#39/#42/#58).
- Rollout sequence one-call supply:
  record_turn_with_initial_entry (developer sections +
  environment_context + prompt items + world sections
  assembled into record_turn inputs; explicit initial/
  world inputs win; sequence selfcheck meta/
  task_started/initial/world/prompt/completion/
  complete, #5/#7/#350/#351).
- Generate one-call supply: generate_dispatch_entry
  (CLI kind verbatim generate-ts/generate-json-schema/
  generate-internal-json-schema to the default-options
  entries, unknown kind errors, #12-14/#335/#341/#346/
  #348).
- Audit flips: Codex_json.float Ryu accept-interval
  digit generation exact (copy-style from cover
  trainer; printf search dropped, ties to even,
  asymmetric interval, #18); rfc3339_valid chrono exact
  (offset seconds, FixedOffset <24h, fraction digits,
  #86); codex_utils_template parse/render exact in
  permissions composition (escapes, byte-offset parse
  errors, duplicate/missing/extra wording; bundled
  sandbox templates render through it, catalog literal
  replace, #206).
Selfcheck 133 checks pass (6 new: tools assembly,
rfc3339 offset seconds, template exact, ryu digits,
generate dispatch, rollout initial sequence; run with
TMPDIR on tmpfs -- on the relatime cache fs the zstd
compress check flakes on ctime/atime, and with /tmp
full the generate checks fail on archive temp files,
both environmental, pre-existing).

Pass 12 verdicts: 355 total (no new findings);
consistent 250 (was 247, flips #18/#86/#206),
version-drift 20, true-diff 75 (was 78, 3 flips out),
blocked-live 10. Density drops: #39/#42/#58 30->25,
#4 25->20, #5 18->14, #0 18->16, #348 10->8, #7/#12
8->6, #334 6->5, #18/#86/#206 ->0 (flips). Remaining
true cluster: host-probe consumption (#298/#307/#310
35, #311 30, #308/#309 25), zstd modelled bytes (#9
28), request tools consumption (#39/#42/#58 25, #4
20), image pixel codec (#241 18), rollout initial/
world/settings live inputs (#7/#350/#351), live
notifications root wiring (#135/#149-151), generate
consumption (#12-14/#335/#341/#346/#348), thread/list
consumption (#8/#138), modelled-byte long tail
(IDNA/pydantic/chardet detector).

Root supply pending flip (protocol entry ready, root/
appserver/provider rebuild + wiring decides):
assemble_request_entry (input ids + request_user_input
tool in one call), record_turn_with_initial_entry
(initial/world block; still needs turn_context
permission_profile, base_instructions text, trigger/
context-window values from root/provider),
generate_dispatch_entry (ts 851/1041, json 335/501,
internal 1), stamp/initial/client_metadata/world_state
entries, thread_settings_applied synthesis, live
notification/projection entries, thread_list/find
filesystem entries, host fact entries, image loader
entries, model/list (already wired).

## ococ overlap candidates (registered only, no replacement)

Per the staged instruction (differential convergence
first, then ococ overlap scan with re-acceptance), this
round only registers candidates. CONTRACT section 6
still applies: anything carrying opencode names/semantics
is dropped or rewritten; only semantics-free code may be
carried over. Summary table occx/OCOC-OVERLAP.md is
coordinator-maintained.

| occx protocol module | ococ counterpart | overlap / note |
|---|---|---|
| codex_json | lib/json.ml (857 lines) | value shape already copy-style reused; parser/printer/error positions -- ococ error wording is Bun/JSONC-shaped, codex needs serde_json wording, so only the scanner core is a candidate |
| codex_state_db / state_runtime_* (sqlite execution) | lib/sqlite_store.ml | sqlite3 CLI child-process backend pattern; occx already uses CLI-child, compare robustness (long-lived child vs per-call) before any swap |
| codex_rollout_thread_list / rollout_filesystem (listing/search) | lib/session_store.ml, lib/session_search.ml, lib/fs_util.ml | directory scan / search mechanics only; rollout format and preview semantics are codex-specific, never fitted onto ococ session shapes |
| codex_idna_* / unicode tables | lib/unicode_norm.ml | NFC decomposition/combining-class tables and case folding; version pinning differs (IDNA 15.1 vs JS normalize), verify table identity first |
| codex_items image dimensions / externalize (#157/#241) | lib/image_resize.ml | host decoder subprocess pattern (ffmpeg) vs modelled decoder; limits/errors are opencode-shaped, engine pattern only |
| codex_model_catalog_entry / openai_models | lib/models_catalog.ml | catalog fetch/cache mechanics only; model semantics, picker and wire shapes are codex-specific |
| codex_permissions_* (probe mechanics) | lib/permission.ml | CONTRACT section 9 hybrid gate already reuses ococ ruleset at root; protocol permission semantics stay transcribed, no swap |
| codex_legacy_encoding_detection (iconv child) | lib/sqrequest.ml + sqrequest/ (HTTP/TLS) | no direct overlap; subprocess-engine pattern shared with sqrequest-adjacent code only |
| codex_output_truncation_utils | lib/tool_output.ml | truncation mechanics; codex marker wording/budgets differ, verify before reuse |
| codex_pattern_ecma / regexp_pydantic_interpreter | lib/fuzzy.ml, lib/fuzzy_accents.ml | weak overlap (matching tables); ECMA/pydantic semantics are codex-side, likely no swap |

## Fix round 12 (T2 protocol, pass 13 probe at ae71e179)
- Mock exec oracle vs occx: request input 4=4 (ids absent occx),
  tools 13 vs 12 flattened (request_user_input absent, goals
  namespace drift), rollout 14 vs 10 (initial dev/env,
  world_state, thread_settings_applied absent), generate-ts
  748 oracle vs 810 occx (source-newer archive types).
- Supply fixes: request id stamping for all 14 ResponseItem
  id_prefix variants; Codex_turn_record_defaults (turn_context
  summary Some(None) placeholder, token_count/task_started
  model_context_window cross-fill, rate-limit limit_id default
  + default snapshot entry); generate validated-path Rust
  Path::components semantics + prettier invoke-failure wording.
- Verdicts 355 -> 360: consistent 253, drift 20, true 77
  (+2 new pass13 findings #355/#359, no cluster flip),
  blocked 10. Root consumption still pending for
  assemble/record/generate entries.

## Fix round 13 (T2 protocol, pass 14 probe)
- Oracle probe surface found: `exec --output-schema <file>`
  reports serde_json errors verbatim ("... is not valid
  JSON: <msg> at line L column C"). 40+ invalid inputs
  probed (EOF/expected/trailing/ident/number/escape/
  control-char/surrogate/recursion/multiline).
- #19 flip: Codex_json parser rewritten serde_json
  1.0.157-exact (grammar + wording + byte columns; peek
  vs consumed vs EOF positions; 128th nested container
  recursion limit; duplicates retained for derive
  duplicate-field). Was: lax grammar (control chars,
  01/1./lone surrogates accepted) + "at offset N" wording.
- #360 new finding (consistent): strict Value parser
  modelled number-out-of-range / -0 normalization /
  last-position dedup; codex build enables
  arbitrary_precision (1e999 valid, -0 preserved) +
  preserve_order (dedup last-wins, first position).
  Strict parser now delegates to Codex_json + dedup.
- #92 flip: thread_of_json_compat decodes turns
  (turn_of_json/turn_error_of_json, itemsView default
  Full) and requires required-but-nullable fields;
  only environments/section/sectionEnteredAt/projectId/
  historyMode default.
- Supply: token_count_entry (default limit_id-codex
  snapshot when usage info present without snapshot,
  parse_default_rate_limit always Some) wired into
  record_turn synthesis (#355 density 5->3);
  fill_turn_complete_ttft_entry (turn_timing saturating
  first-token minus start) re-exported from binary
  entry (#359 density 5->3). #71 density 10->5 (parse
  columns exact; derive errors still bare wording).
- Verdicts 360 -> 361: consistent 256 (+flips #19/#92,
  +new #360), drift 20, true 75 (-2 flips), blocked 10.
  Root consumption still pending for assemble/record/
  generate entries; ttft instants + context-window value
  root/provider-owned.

## Fix round 14 (T2 protocol, pass 15 probe pending)
- Exec turn one-call root supply (new
  codex_exec_turn_supply): pass 13/14 pattern was every
  supply entry existing and root consuming none. Three
  root calls now cover the exec turn, live values only:
  exec_session_entry (session_meta built protocol-side,
  base_instructions_text explicit field, #350),
  prepare_exec_turn_entry (initial developer/environment/
  prompt items assembled once; plan_request_input is those
  items serialized + id-stamped, plan_request_tools
  carries request_user_input when enabled, world_state,
  turn_context, task_started attribution trigger +
  model_context_window), record_exec_turn_entry (initial/
  world/context from plan, thread_settings_applied derived
  when permission_profile or legacy_sandbox_policy
  supplied, usage record + token_count default snapshot,
  task_complete duration + ttft from instants). Wiring
  contract in module header: root replaces hand-built
  session_meta/record_turn inputs in codex_session.ml +
  main.ml exec path, passes config policy + catalog
  window + trigger "exec" + first-token instant, and
  stops appending history.jsonl on exec (#345 root-owned).
  Generate stays generate_dispatch_entry. Density down
  #4/#5/#39/#42/#58/#334/#350/#351; flips wait on root
  consumption + pass 15 mock probe.
- Protected targets host execution (#167/#168/#170 flips):
  protected_link_paths rewritten as the upstream links
  state machine (new finding #361: components after a
  symlink were never walked, absolute targets appended
  under the link directory, traversed-parent entries
  dropped on cycle, requires-directory tail lost;
  missing_prefix skipped non-absent prefix errors;
  ambient cannot_mount probed ancestors above the root).
  protect_metadata_symlink_targets exclusion fold
  implemented (was an injected callback nobody supplied;
  Enforcement.writable_root regained protected_entries,
  BTreeSet order). Host entries in
  codex_permissions_filesystem_facts execute through
  host_fs_probe (protected_link_paths_entry,
  metadata_link_paths_entry, resolve_denied_path_entry,
  protect_metadata_symlink_targets_entry,
  protect_ambient_metadata_entry); sandbox/root supply no
  probe. Real-symlink selfcheck vectors (chain fold,
  missing suffix, absolute target, cycle wording, ambient
  Linux fallback).
- Read-deny matcher constructors (#225 flip, new #362):
  try_new_read_deny_matcher_with_context composition
  (has_context gate + validate_context_paths + strict
  ReturnError prepare); relative deny globs resolve
  against cwd, home-relative against executor home with
  separator trim (were returned unresolved and never
  matched); invalid globs fail strict with upstream
  wording frame (globset error detail modelled);
  DenyReadValidator prepare error propagates verbatim,
  only violations map to SHADOWED. Sandbox consumption
  counted #35/#298.
- Verdicts 361 -> 363: consistent 262 (+flips
  #167/#168/#170/#225, +new #361/#362), drift 20, true 71
  (-4 flips), blocked 10. Selfcheck 142 -> 152, all pass;
  no consistent-to-true regression in selfcheck.
  Remaining true cluster: host-probe consumption
  (#298/#307/#310 35, #311 30, #308/#309 25), zstd
  modelled bytes (#9 28), request tools consumption
  (#39/#42/#58 22, #4 18), image pixel codec (#241 18),
  rollout initial/world/settings root inputs, live
  notifications, generate consumption, modelled-byte
  long tail (IDNA/pydantic/chardet detector).

## Fix round 15 (T2 protocol, pass 16 probe)
- Frozen list: pass 15 protocol true-diff 71 (largest
  cluster), registry 363. Only frozen clusters fixed;
  new deep-scan findings registered #363-#365 (all
  consistent after fix, classified new coverage, no
  recurrence of a flipped verdict).
- Pass 16 probes (binary rebuilt in
  ~/.cache/occx-build-protocol-r15 at a920e208 + this
  round's protocol edits + parallel tracks' in-progress
  fix15 edits; isolated CODEX_HOME under
  ~/.cache/pass16-protocol, mock SSE oracle 19001 /
  occx 19002, dummy env key): exec request input 4 = 4
  (message ids still absent occx), tools flattened
  13 = 13 (message_user.request_user_input + goals
  namespace = source shape, drift #344/#353),
  client_metadata = oracle key set + originator (drift
  #343); rollout 10 vs oracle 14 (initial developer/
  user-context items, world_state, thread_settings_
  applied still missing; session_meta base_instructions
  null #350, task_started trigger/context null #351,
  turn_context missing permission_profile/active/
  multi_agent/realtime); threads row model null,
  approval on-request vs oracle never/gpt-mock,
  history.jsonl still written (#345); generate-ts 875
  vs oracle 748 (source-newer archive), generate-json-
  schema 333 vs 318, generate-internal-json-schema
  still not-yet-implemented in binary (0 vs 1, #348);
  login status Not logged in exit 1 = oracle. Remaining
  binary gaps are root/appserver/provider consumption,
  not protocol bodies.
- Cluster A request/rollout supply (#365): stamp
  replaces null/empty ids (assign_missing_item_id
  is_none_or empty; was absent-only), with_message_id
  empty-id arm; world_state duplicate section keys
  collapse BTreeMap last-wins; prepare plan turn_context
  is the persisted context_item_with_mode shape (legacy
  policy normalized to required permission_profile at
  prepare time, reviewer/disabled/summary/multi-agent/
  realtime present; new live_* fields for reviewer,
  active profile, comp_hash, collaboration, multi-agent,
  realtime, cyber, disabled plugins, direct-only
  namespaces, None = construction default); record
  synthesizes assistant item for empty output with agent
  text, cumulative turn/thread usage explicit fields.
- Cluster B protected/matcher (#363): resolve_roots
  writable-root read_only_subpaths are existence-based
  default_read_only_subpaths (explicit entries filtered,
  narrower non-write carveouts added, .codex missing-
  protected only for cwd root) and protected_metadata_
  names matcher-based; round-2 shape conflated both as
  all four metadata children. Gitdir pointer Path::join
  exact in all three forms (absolute replaces base, ~
  literal after join; host form concatenated absolute
  targets, probe form expanded ~). Compatibility:
  preserve-temp HashSet dedup, cwd_abs normalized
  filter, TMPDIR normalized, slash-tmp existence.
- Cluster C generate (#364): io error Display
  "{strerror} (os error N)", Failed to create {parent}
  vs Failed to write {path} split (mkdir Unix_error
  previously escaped uncaught), Prettier true spawn
  (PATH search, ENOENT vs EACCES for directory/non-
  executable, ExitStatus exit/signal Display; shell
  route collapsed signals, invoke literal was broken).
  IO helpers split to codex_generate_export_io (131
  lines) keeping binary entry under 2000.
- Pinned before fix: 7 new selfcheck cases, 5 FAIL +
  1 uncaught Unix_error + 1 already passing (explicit
  .git write unprotects); plus record empty-output/
  cumulative case. Selfcheck 152 -> 160, all pass
  (TMPDIR on tmpfs; compress-rollout check passes, no
  environmental failure reproduced this round). No
  consistent-to-true regression in selfcheck.
- Verdicts 363 -> 366: consistent 265 (+new #363/
  #364/#365, no flips -- verdicts not flipped ahead of
  consumption), drift 20, true 71 (unchanged), blocked
  10. Density down: #39/#42/#58 22->18, #4 18->15,
  #35 15->12, #229/#230 15->10, #233 12->8, #2/#5/#223
  10->8, #350/#351 8->6, #348 8->6, #12 6->5, #7 5->4,
  #334 3->2. Remaining true cluster: host-probe
  consumption (#298/#307/#310 35, #311 30, #308/#309
  25), zstd modelled bytes (#9 28), request/rollout
  root consumption (#39/#42/#58 18, #4 15), image
  pixel codec (#241 18), live notifications, generate
  consumption, modelled-byte long tail.
- Root supply pending flip (protocol entry ready,
  root/appserver/provider/sandbox wiring decides):
  exec_session_entry / prepare_exec_turn_entry /
  record_exec_turn_entry three-call contract (new live_*
  context fields + cumulative usage fields explicit;
  base_instructions text, permission profile or legacy
  policy, catalog window, trigger "exec", first-token
  instant root-owned; stop history.jsonl append #345),
  generate_dispatch_entry, stamp/assemble entries,
  thread_list/find filesystem entries, host fact
  entries, live notification/projection entries, image
  loader entries.

## Fix round 16 (T2 protocol, upstream unit-test surface)

- User redirect mid-round: stop pure scanning, scan the
  upstream unit-test surface (protocol-priority subset by
  main path + existing true clusters, not full suite),
  semantic 1:1 only. Pre-redirect supply work retained
  after review: assemble/record assign_missing_item_id for
  every variant + stamp turn/create passthrough + Ryu
  create_time (plan request id = persisted initial id),
  generate IO exact (DirBuilder create_dir_all EEXIST,
  errno-preserving read/write, Failed to read/write trim
  contexts, full errno table), AbsolutePathBufGuard
  deserialize supply.
- Registered 109 upstream cases in
  codex_upstream_unit_test_registry (response_item_id 5,
  exec_output 8, precomputed_exports 2, absolute-path 35,
  rollout policy 9, rollout list_files 5,
  request_user_input 2, error 33, permission intersection
  10): consistent 92, true 9, blocked 8 (windows cfg /
  macOS / async scan / ignored child harness), drift 0.
- Pinned before fix: 5 root clusters failed in selfcheck
  (raw ResponseItem id object silently dropped vs
  OptionalWireItemId string-only; reply_id leaked through
  extra_fields on roundtrip vs serde skip; policy MCP
  read snake_case link_id/mcp_app_* vs camelCase wire so
  ambiguous-account never fired; symlinked rollout counted
  as list candidate vs DirEntry file_type; CodexErr Debug
  snake kind + 2000ms vs PascalCase + Duration 2s), plus
  pre-redirect pins (4 FAIL + 1 uncaught Sys_error).
  All fixed protocol-side; selfcheck 160 -> 185.
- Remaining true in test registry: sibling rollout
  candidate collect/capacity (only prefetch gate exists)
  and 8 permission-intersection host-fact cases (body
  present, per-case semantics unpinned, #229/#230).
- Verdicts 366 -> 367: consistent 267 (flip #49
  absolute-path + new #366), drift 20, true 70 (-1),
  blocked 10. Density down assemble/record/generate/
  error/list clusters; flips beyond #49 still wait on
  root/appserver/provider/sandbox consumption
  (exec_session/prepare/record three calls,
  generate_dispatch, host fact entries, live
  notifications, thread_list filesystem entry).
- ococ overlap registry only, no replacement.

## Completeness round (T2 protocol, 2026-12-24 redirect)

User redirect: completeness before correctness; stop
fixing/acceptance, register + transcribe the whole
remaining upstream surface of this line (production +
test assertion semantics), semantic 1:1, no test code
copied.

Scope (owning-crate census definition): protocol /
history / rollout / state + prompts + app-server-protocol
type/schema/export/thread-history surface + named utils
(absolute-path, path-uri, output-truncation, string,
json-equality, model-facing-id, redacted-string).

- Tests registered: 1,564 total (protocol 399, rollout
  199, history 44, state 267, app-server-protocol 393,
  prompts 74, utils 188 = path-uri 98 + absolute-path 35
  + output-truncation 25 + string 24 + json-equality 6).
  Per-crate registry modules:
  codex_protocol_crate_unit_test_registry (399),
  codex_rollout_history_unit_test_registry (243),
  codex_state_crate_unit_test_registry (267),
  codex_app_server_protocol_unit_test_registry (393),
  codex_prompts_utils_unit_test_registry (262). Each case
  carries crate/file/name + assertion-semantics descriptor
  + status: Already_pinned 109 (fix-round-16 subset with
  selfcheck pins + verdicts 92 consistent / 9 true /
  8 blocked / 0 drift, unchanged) + Registered_semantics
  1,455 new (assertion semantics registered against the
  transcribed production body; correctness verdict
  deferred per redirect).
- Production registered: 287 non-test modules
  (protocol 70, history 14, rollout 32, state 53, prompts
  21, app-server-protocol 76, utils 21) in
  codex_production_surface_registry; 1,590 pub fns in
  codex_production_pubfn_registry with name-mapping class:
  Present_exact 1,112, Present_prefixed 123 (transcribed
  under type-prefixed occx name), Builder_setter 36,
  Duplicate_name 27 (trait impls), Unmapped_name 292.
- Remaining list: the 292 Unmapped_name pub fns in
  codex_production_surface_registry (state 112, rollout
  67, protocol 52, history 27, app-server-protocol 25,
  utils 9) have no exact/prefixed occx identifier; body
  may exist under an unrelated name, mapping not yet
  registered. Plus correctness verdicts for the 1,455
  Registered_semantics test cases (deferred by redirect,
  not unregistered surface).
- New files all <= 2,000 lines, semantic names; selfcheck
  registry-completeness check extended with the totals.

## Completeness round: 292 Unmapped_name pub fns (2026-12-24)

All 292 previously Unmapped_name production pub fns (protocol 52,
history 27, rollout 67, state 112, app-server-protocol 25,
utils 9) are now mapped and transcribed semantic 1:1
(completeness before correctness, no test code copied):
codex_pubfn_residual_values (shared record/table layer),
codex_pubfn_residual_protocol (52), codex_pubfn_residual_history
(27), codex_pubfn_residual_rollout_files (46),
codex_pubfn_residual_rollout_recorder (21),
codex_pubfn_residual_state_store (45),
codex_pubfn_residual_state_runtime (36),
codex_pubfn_residual_state_threads (31),
codex_pubfn_residual_appserver_utils (34), mapping registry
codex_pubfn_residual_registry (292 entries). 291 map to the exact
snake_case name, RolloutItem::EventMsg to event_msg_rollout_item.
Production registries updated: Present_exact 1112 -> 1403,
Unmapped_name 292 -> 0. Live backends (SQLite pool/tokio/ripgrep/
zstd/blake3) enter as callbacks or row/path inputs; decision
logic, SQL semantics, constants and error strings are upstream.

## Completeness deepening: model byte surface (2026-12-24)

Registry re-verified name-by-name against upstream 52baeae:
1,564 unit-test cases across the six registry modules
(protocol 399, rollout/history 243, state 267,
app-server-protocol 393, prompts/utils 262), 0 missing,
0 duplicates; remaining unregistered 0 confirmed.

Shallow pins deepened: all 105 Registered_semantics cases
from protocol/src/models.rs (63) and
protocol/src/openai_models.rs (42) are now executable
semantic 1:1 pins in codex_model_byte_surface_semantics
(1,718 lines), run by codex_protocol_selfcheck
(187 -> 293 checks, all green, dune -j 2), and flipped to
Already_pinned in codex_protocol_crate_unit_test_registry
(protocol Registered_semantics 341 -> 236).

Production-body deviations the pins exposed, fixed 1:1:
DEFAULT_IMAGE_DETAIL is High (MCP image projection said
auto); PermissionProfile legacy pre-tagged rollout shape
deserializes (deny_unknown_fields, network/file_system);
glob_scan_max_depth 0 rejected as NonZeroUsize in
FileSystemPermissions (canonical arm also deny_unknown)
and ManagedFileSystemPermissions;
PermissionProfile::from_runtime_permissions no longer
collapses unrestricted+enabled to Disabled (only
with_enforcement Disabled does; new
permission_profile_from_runtime_permissions_with_enforcement);
ModelMessages-tree fields without skip_serializing_if
serialize null (instructions_template, approvals,
collaboration_modes, auto_review, permissions,
multi_agent, and their nested non-skip fields);
ApprovalMessages request_permissions_tool alias accepted;
intelligent_ui_instructions malformed value dropped
(DefaultOnError); unknown tool_mode omitted on decode;
malformed upgrade retirement_at omitted
(deserialize_optional_rfc3339_timestamp);
ModelsResponse legacy base_instructions always emitted
(empty string when no template) and consumed on decode
instead of retained in extra; ModelInfo serialization in
upstream declaration order (guardian first,
available_access_programs before availability_nux,
model_messages after upgrade) with
supports_experimental_context/use_responses_lite/
supports_reasoning_effort_updates/node_repl_* always
emitted; ReasoningEffort open-string JsonSchema
(minLength 1) transcribed; ResponseInputItem wire codec
added to Codex_response_item_content_projection
(custom-tool name is Option upstream); test_model fixture
presence fields back to None.

## Completeness deepening round 2: protocol event byte surface (2026-12-24)

Registry re-verified name-by-name against upstream 52baeae:
1,564 unit-test cases across the six registry modules
(protocol 399, rollout/history 243, state 267,
app-server-protocol 393, prompts/utils 262), 0 missing,
0 duplicates; remaining unregistered 0 confirmed.

Shallow pins deepened: all 64 Registered_semantics cases
from protocol/src/protocol.rs are now executable semantic
1:1 pins in codex_protocol_event_byte_surface_semantics
(1,155 lines), run by codex_protocol_selfcheck
(293 -> 358 checks incl. pin-count, all green, dune -j 2),
and flipped to Already_pinned in
codex_protocol_crate_unit_test_registry (protocol
Registered_semantics 236 -> 172; total Already_pinned
214 -> 278, Registered_semantics 1,350 -> 1,286).

Production-body deviations the pins exposed, fixed 1:1:
legacy flat dynamic_tools in SessionMeta decode group by
namespace in first-seen order with defer_loading defaulting
to not exposeToContext (canonical/legacy mixing rejected,
normalize_dynamic_tool_specs); unknown history_mode
rejected instead of silently legacy; TurnContextItem split
file_system_sandbox_policy honoured under the legacy
policy's enforcement + network (present permission_profile
wins outright; malformed split path falls back to
restricted-empty so legacy grants are not regained);
ItemStartedEvent started_at_ms required on decode; typed
SessionSource restriction_product / matches_product_
restriction; typed InterAgentCommunication new/new_encrypted/
set_turn_id_if_missing/to_response_input_item (commentary
phase, id+passthrough cleared)/to_model_input_item envelope;
typed SandboxPolicy constructors + full-disk read/write/
network flags and GranularApprovalConfig field-driven
accessors; SandboxPolicy::get_writable_roots_with_cwd
(explicit roots + cwd + /tmp + $TMPDIR, existence-based
metadata subpaths, .codex protected-when-missing only for
cwd); legacy user-message event always emits
local_images/local_audio/text_elements (no skip-empty).

## Completeness deepening round 3: permissions byte surface (2026-12-24)

Shallow pins deepened: all 55 Registered_semantics cases
from protocol/src/permissions_tests.rs are now executable
semantic 1:1 pins in codex_permissions_byte_surface_semantics
(1,211 lines), run by codex_protocol_selfcheck
(358 -> 414 checks incl. pin-count, all green, dune -j 2),
and flipped to Already_pinned in
codex_protocol_crate_unit_test_registry (protocol
Registered_semantics 172 -> 117; total Already_pinned
278 -> 333, Registered_semantics 1,286 -> 1,231).
Platform cfg arms pin the same production semantics through
convention-parameterized bodies on Linux (Windows slash-tmp,
macOS system-alias normalization); the racer case pins its
deterministic core (preserving projection never rebinds
through a swapped mutable ancestor) and the symlinked
TMPDIR case sets TMPDIR in-process.

Production-body deviations the pins exposed, fixed 1:1:
new codex_permissions_uri_matcher (500 lines) transcribes
path_access.rs PathAccessMatcher + permissions.rs URI
surface (resolved_entries(context), file_system_root,
resolve_access/can_write_path PathUri forms, prepared
read-deny matcher with executor-home glob resolution,
Windows case-insensitive / POSIX literal-backslash glob
matching, opaque/encoded-component fail-closed) over
Codex_path_uri; new codex_permissions_root_projection
(180 lines) composes enforcement roots with
protect_ambient_metadata + protect_metadata_symlink_targets
in upstream writable_roots order (ambient roots, nested
project exclusion retention, inherited/optional-read
sources, Linux-mounts existing-root filter), which module
order had left unwired; canonicalize_preserving_symlinks
keeps the logical spelling under nested symlinks (was
resolving every symlink, collapsing symlinked writable /
readable / unreadable roots to targets);
resolve_roots keeps policy root order, filters grants
shadowed at their own specificity (matches_write_access:
write+deny at one root materializes nothing), adds
resolved-gitdir read carveouts under the containing root,
and carveouts use the effective path when the raw spelling
escapes the root; readable roots keep policy order;
WritableRoot::is_path_writable honours protected entries
and protected metadata names; legacy SandboxPolicy
writable roots carry no metadata names (compatibility
fallback); relative cwd absolutizes against the process
cwd in local policy context / candidate resolution /
workspace-write cwd binding.

Integrator follow-ups: Policy.get_writable_roots_with_cwd_
preserving_mutable_paths and semantic_signature still use
the unprotected Enforcement resolve (module order);
Codex_permissions_root_projection is the protected
composition to rewire them to. Remaining protocol shallow
pins: 117 (sanitized_git_url 22, executed_tool_calls 16,
permissions target/local_aliases/approved 17, rest small).

## Completeness deepening round 4: sanitized URL, executed
## tool calls, executor target (2026-12-24)

Shallow pins deepened: all 22 sanitized_git_url_tests.rs and
16 models/executed_tool_calls_tests.rs cases are now
executable semantic 1:1 pins in
codex_sanitized_url_executed_call_semantics (1,344 lines),
and all 10 permissions/target_tests.rs, 4
permissions/target_approved_materialization_tests.rs and 3
permissions/local_aliases_tests.rs cases in
codex_permissions_target_local_alias_semantics (937 lines),
run by codex_protocol_selfcheck (414 -> 471 checks incl.
pin counts, all green, dune -j 2), and flipped to
Already_pinned in codex_protocol_crate_unit_test_registry
(protocol Registered_semantics 117 -> 62; total
Already_pinned 333 -> 388, Registered_semantics
1,231 -> 1,176). The macOS-only local_aliases cases pin the
same production semantics through the explicit macOS arm
with host probes injected (system-alias normalization over
a symlinked scratch root; filesystem case sensitivity from
the real scratch filesystem plus a forced-insensitive arm);
the Linux root-metadata case runs natively.

Production-body deviations the pins exposed, fixed 1:1:
SanitizedGitUrl SCP bracketed-IPv6 opaque paths keep spaces
and raw percent bytes (blanket space rejection removed),
unclosed bracket hosts and non-numeric ports are malformed,
empty file:// authority is credential-free, scheme matching
is case-insensitive, and the auxiliary-types duplicate
sanitizer now delegates to the canonical body failing
closed; executed-tool-call bounding transcribed in upstream
order (generic metadata largest-first with resource
retention, tiny-value whole-field removal, sources,
argument truncation carrying savings across outputs,
remaining metadata with markers first, marker clearing,
per-item budget distribution with UTF-8 name truncation),
retain_tool_resource_access clears non-resource values and
retain-or-omit acts per call, append of no calls is a
no-op, mark-complete materializes the empty call list,
clear_executed_tool_calls clears cell/completion and drops
a default passthrough, has_same_tool_result_metadata and
host-only decode added, Models inventory honours
omitted-calls/name-truncation fields, and the auxiliary
source-field bound is 128; new
codex_permissions_executor_target (719 lines) transcribes
target.rs + deny_read_validator.rs + local_aliases.rs URI
compositions (strict context matcher, approved-command
materialization declining root/unresolvable denials,
workspace_write_with_path_uris, unreadable roots/globs,
managed-denial validation, project-roots materialization,
local matching with metadata case-alias second view) over
the round-3 URI matcher; deny-read globs fail closed on
metacharacters in executor home/cwd facts; a bare Windows
drive root renders C:\ in inferred native strings; native
entry resolution converts file:// entry spellings to
inferred native paths; Linux-mounts writable roots absorb
direct-child protected-metadata entries under a writable
filesystem root (inherits_root_metadata).

Remaining protocol shallow pins: 62 (config_types 8,
items 5, agent_path 5, account 5, item_metadata 4, rest
small); remaining across the partition registries: 1,176.

## Completeness deepening round 5: protocol residual surface
## (2026-12-24)

Shallow pins deepened: the last 62 Registered_semantics cases
of the protocol crate (account 5, agent_path 5, approvals 2,
auth 1, capabilities 1, config_types 8, context_window_id 1,
conversation_start_params 1, items 5, mcp 3,
models/configuration_update 2, models/item_metadata 4,
openai_models access_programs 2 + catalog_selection 2 +
guardian 3 + memento_v2 1 + plugins 1 + reasoning_effort 2,
permission_profile_snapshot 1, realtime 1, request_country 2,
session_id 2, shell_environment 6, thread_id 1) are now
executable semantic 1:1 pins in
codex_protocol_residual_surface_semantics (1,217 lines), run
by codex_protocol_selfcheck (471 -> 534 checks incl. pin
count, all green, dune -j 2), and flipped to Already_pinned
in codex_protocol_crate_unit_test_registry (protocol
Registered_semantics 62 -> 0, the crate registry is fully
pinned; total Already_pinned 388 -> 450, Registered_semantics
1,176 -> 1,114). Windows cfg arms (shell core allowlist,
override and tool-call-id case-insensitive removal, PATHEXT
insertion) pin the same production semantics through
convention-parameterized bodies on Linux; the command
scrubber case reads the scrubbed environment back from a
real child process.

Production-body deviations the pins exposed, fixed 1:1:
config_types gains ProfileV2Name validation (plain ASCII
name, error carries the value), WebSearchContextSize /
WebSearchLocation / WebSearchToolConfig with overlay-
preferring merge, ModeKind TUI visibility +
TUI_VISIBLE_COLLABORATION_MODES, and CollaborationModeMask
apply_mask / with_updates (double-option clearing);
selected capability roots decode their path through
PathUri first (foreign file:///C:/... accepted, stored and
serialized as the canonical URI) with the legacy native-path
conversion as fallback, instead of keeping the raw string;
ConversationStartParams Debug renders only output_modality,
initial_items_count and version non-exhaustively, redacting
text/instructions/transport; passthrough content_token_count
is Option<u64> DefaultOnError (negative/fractional/non-number
degrade to None, never block loading, never replayed);
realtime frame decode requires the voice_transcript payload
(empty channels is an error, role/text required) instead of
defaulting an empty transcript; shell populate_env and
set_tool_call_id_env_var gain platform arms (Windows core
allowlist, case-insensitive override/tool-call removal) and
create_env_from_vars routes through them; mcp Resource /
from_mcp_value transcribed with the lossy size decode
(i64-exact incl. negatives, beyond-i64 u64 degrades to
None); catalog_selection find_model (hidden selectable,
visible-only suggestions in catalog order) and
ensure_reasoning_effort_supported (exact advertised effort,
upstream error wording) plus typed
ModelInfo::resolve_reasoning_effort (Ultra override/Max/
last-non-Ultra/Medium, Persistent -> Custom "disabled") in
codex_model_catalog_precision; ThreadId/SessionId default
entries (fresh UUIDv7, never nil).

Remaining shallow pins: protocol crate 0; remaining across
the partition registries: 1,114 (rollout/history 229, state
267, app-server-protocol 391, prompts/utils 227).

## Completeness deepening round 6: path-uri surface
## (2026-12-24)

Shallow pins deepened: all 98 Registered_semantics cases of
utils/path-uri (tests.rs 67, api_path_string_tests.rs 18 incl.
the shared render-case table, config_path_tests.rs 4,
environment_path_uri_tests.rs 6, platform_tests.rs 3) are now
executable semantic 1:1 pins in
codex_path_uri_surface_semantics (1,503 lines), run by
codex_protocol_selfcheck (534 -> 633 checks incl. pin count,
all green, dune -j 2), and flipped to Already_pinned in
codex_prompts_utils_unit_test_registry (prompts/utils
Registered_semantics 227 -> 129; total Already_pinned
450 -> 548, Registered_semantics 1,114 -> 1,016). Windows cfg
arms (namespace/non-Unicode opaque fallbacks, host-native
round-trips) pin the same production semantics through the
convention-parameterized entries on Linux.

Production-body deviations the pins exposed, fixed 1:1 in
codex_path_uri: inferred_native_path_string now renders
through the inferred convention's LegacyAppPathString
conversion with URI-spelling fallback (was a hand-rolled
subset: file://server/ rendered as a UNC root, opaque
fallbacks never rendered, ambiguous /C:/ and \\localhost\
spellings lost their native text); a UNC server the url
crate would rewrite (non-ASCII/punycode domain,
percent-decoded host, non-canonical IPv4 such as
0x7f000001) falls back to the opaque encoding instead of
naming an ordinary URI, so config-path resolution rejects
those lossy denials; parse_link_path rejects a leading C|
drive-pipe spelling and rewritten UNC servers before URL
normalization; windows check_file_access consumes the
drive/share root before the filename checks (NUL as a
parent directory on a drive path is ordinary); new
from_abs_path_windows transcribes the Windows-host
from_abs_path arm (single-component device namespace root
gains its trailing separator in the opaque payload).

Remaining shallow pins: 1,016 (rollout/history 229, state
267, app-server-protocol 391, prompts/utils 129 =
prompts 74 + output-truncation 25 + string 24 +
json-equality 6).

## Completeness deepening round 7: utils truncation/string/json-equality surface
## (2026-12-24)

Shallow pins deepened: all 55 Registered_semantics cases of
the protocol-owned utils crates (utils/output-truncation
truncate_tests.rs 25, utils/string json.rs 2 + lib.rs 7 +
truncate/tests.rs 15, utils/json-equality tests.rs 6) are
now executable semantic 1:1 pins in
codex_utils_truncation_surface_semantics (656 lines), run by
codex_protocol_selfcheck (633 -> 689 checks incl. pin count,
all green, dune -j 2), and flipped to Already_pinned in
codex_prompts_utils_unit_test_registry (prompts/utils
Registered_semantics 129 -> 74, all prompts; total
Registered_semantics 1,016 -> 961). Borrowed/owned Cow and
allocation-identity assertions pin observable counterparts
(physical identity for the borrowed MCP result, value and
boundary equality for owned-vs-borrowed formatters, the
preserved image URL across truncation).

Production-body deviations the pins exposed, fixed 1:1 in
codex_output_truncation_utils: split_string
(utils/string truncate.rs, private upstream) was missing
and is now transcribed (removed-char count, prefix/suffix
byte budgets, UTF-8 boundaries, overlapping budgets clamp
without removal); json_equivalent now transcribes the
upstream RawValue raw-text comparison (container span
index, leaf/immediate-parent byte compare, common-prefix
field walk then hash lookup with repeated-key refusal,
MAX_DEPTH 64 identical-subtree match) instead of parsing
through Codex_json, whose serde 127 recursion limit
declined the 1,000-deep identical-subtree case upstream
accepts. ococ overlap registered only (lib/tui_util.ml et
al. opencode truncation helpers, no codex semantics);
nothing reused.

Remaining shallow pins: 961 (rollout/history 229, state
267, app-server-protocol 391, prompts 74).

## Completeness deepening round 8: prompts surface
## (2026-12-24)

Shallow pins deepened: all 74 Registered_semantics cases of
the prompts crate (guardian_instructions 5,
model_instructions 4, model_messages apps 2 +
incremental_tools 2 + plugins 5, multi_agent_instructions 1,
permissions_instructions approval_instructions 2 +
writable_roots 5, permissions_instructions 35, realtime 4,
review_exit 2, review_request 4, update_plan_instructions 3)
are now executable semantic 1:1 pins in
codex_prompts_surface_semantics (1,613 lines), run by
codex_protocol_selfcheck (689 -> 764 checks incl. pin count,
all green, dune -j 2), and flipped to Already_pinned in
codex_prompts_utils_unit_test_registry (prompts/utils
Registered_semantics 74 -> 0, that registry is fully pinned;
total Registered_semantics 961 -> 887). Modelled deltas pin
their observable surface as in prior rounds: PermissionProfile
fact gathering injected as prepared facts, guardian-context
TRANSCRIPT_JSON_INSTRUCTIONS/truncate_text supplied to the
guardian bodies (truncate_text transcribed from
guardian-context/src/truncation.rs), realtime name lookup
injected, CodexCachedStr storage sharing as physical string
identity, fragment role/kind/markers asserted alongside the
rendered text.

Production-body deviations the pins exposed: none. The
prompts production bodies (Codex_prompts_model_messages,
Codex_model_message_families,
Codex_permissions_instructions_composition,
Codex_multi_agent_role_instructions) already matched every
upstream assertion, including catalog-vs-bundled whitespace
identity, suppressed-roots budget refund, path-warning
presentation bounds, and granular heading gates. ococ
overlap registered only (ococ has no codex prompts surface);
nothing reused.

Remaining shallow pins: 887 (rollout/history 229, state
267, app-server-protocol 391).

## Completeness deepening round 9: history crate surface
## (2026-12-24)

Shallow pins deepened: all 44 Registered_semantics cases of the
history crate (compaction_checkpoint 1, heartbeat 1,
reconciled_retained_context 3, retained_context 10, tests.rs 29)
are now executable semantic 1:1 pins in
codex_history_retained_surface_semantics (901 lines) +
codex_history_wire_surface_semantics (1,434 lines), run by
codex_protocol_selfcheck (764 -> 809 checks incl. pin count,
dune -j 2; the pre-existing compress-rollout check is flaky under
concurrent load, failing identically on the round-8 baseline),
and flipped to Already_pinned in
codex_rollout_history_unit_test_registry (rollout/history
Registered_semantics 229 -> 185, all rollout; total
Registered_semantics 887 -> 843). Modelled deltas pin their
observable surface as in prior rounds: canonical JSON equality,
ThreadContextIds revision allocator injected deterministically,
restore surviving-item orders and turn_context compatibility
fields caller-supplied per the production bodies' documented
deltas, text capacity as empty text, earlier-reader shapes
decoded through the typed wire.

Production-body deviations the pins exposed, fixed 1:1:
RetainedContext default user_messages_incomplete is false in
memory (missing_message_history=true is only the serde default
for legacy checkpoints); delivered-assistant record reuses a
host-captured retained_source revision on replay instead of
re-minting; Typed_inter_agent_communication preserves its
sibling id_allocation (dropped before). Bodies transcribed:
RetainedContext::source, record_and_capture (bound-first +
captured source fill), MessageRetention::saved,
InitialHistory get_history_mode/get_dynamic_tools/
get_multi_agent_version, ResponseItemEnvelope realtime handoff /
session-input projections, RolloutItem realtime_item/event_msg
accessors, and the RolloutItemWire JsonSchema shape (13 oneOf
variants, sibling metadata, ItemPayload/CompactedItem sidecar
refs). ococ overlap registered only (ococ has no codex history
surface); nothing reused.

Remaining shallow pins: 843 (rollout 185, state 267,
app-server-protocol 391).

## Completeness deepening round 10: app-server projection +
## turn-metadata extraction surface (2026-12-24)

Shallow pins deepened: 40 Registered_semantics cases of the
app-server-protocol crate (protocol/event_mapping.rs tests 6,
protocol/item_builders_tests.rs 4,
protocol/live_thread_projection_tests.rs 10,
protocol/thread_history_projection_tests.rs 7, and the non-MCP
turn_metadata_extractors activity 3 + agents 4 + attachments 1 +
extraction 4 + images 1) are now executable semantic 1:1 pins in
codex_app_server_projection_surface_semantics (1,003 lines) +
codex_turn_metadata_extraction_surface_semantics (327 lines),
run by codex_protocol_selfcheck (809 -> 851 checks incl. pin
counts, all green, dune -j 2; the pre-existing compress-rollout
check flaked once under concurrent load and passed on rerun),
and flipped to Already_pinned in
codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 391 -> 351; total
Registered_semantics 843 -> 803). Modelled deltas pin their
observable surface as in prior rounds: core events fed as
snake_case wire JSON, notifications as (method, params),
ThreadItems as flat camelCase payload plus lifecycle
timestamps, builder UUIDv7 id generators injected
deterministically, canonical JSON equality, and a missing
contentTokenCount pinned at the notification constructor's null
default.

Production-body deviations the pins exposed, fixed 1:1: steer
records now take client_id in content order (the recursion took
it first, so it landed on the last steer record) and a text
steer input re-serializes the serde-default empty
text_elements; command-execution items render cwd as a
LegacyAppPathString instead of the core PathUri spelling;
file-change display paths are UTF-8-lossy (invalid bytes become
U+FFFD); Extension turn items unwrap the flattened kind-tagged
envelope (image_gen.generation/clock.sleep/web.search) to the
app-server payload type instead of passing through as
"extension"; ThreadItem::new strips a foreign (non-native
convention) imageGeneration savedPath, keeping it as
savedPathDisplay only when no savedPathUri identifies it. ococ
overlap registered only (ococ has no codex app-server
projection or turn-metadata extraction surface); nothing
reused.

Remaining shallow pins: 803 (rollout 185, state 267,
app-server-protocol 351, of which turn_metadata_extractors
mcp_tests 23).

## Completeness deepening round 11: app-server MCP extraction +
## wire surface (2026-12-24)

Shallow pins deepened: 47 Registered_semantics cases of the
app-server-protocol crate (turn_metadata_extractors/mcp_tests.rs
23, protocol/common_tests.rs 5, experimental_api.rs 5,
protocol/v2/user_verification_tests.rs 4,
protocol/v2/remote_control_tests.rs 3, protocol/v2/config_tests.rs
2, protocol/voice_backend_contract_tests.rs 2,
protocol/v2/model_provider_error_tests.rs 1,
export_user_verification_tests.rs 2) are now executable semantic
1:1 pins in codex_app_server_mcp_wire_surface_semantics (1,588
lines), run by codex_protocol_selfcheck (851 -> 899 checks incl.
pin count, all green, dune -j 2), and flipped to Already_pinned in
codex_app_server_protocol_unit_test_registry (app-server-protocol
Registered_semantics 351 -> 304; total Registered_semantics
803 -> 756). Modelled deltas pin their observable surface as in
prior rounds: items fed as camelCase ThreadItemPayload wire JSON,
records compared through serde wire rendering, canonical JSON
equality, the generated elicitation TS/JSON fed to the export
filters in upstream generated shape (verification arm first), and
the non-UTF8 PathBuf carried as raw bytes where upstream
serialization fails.

Production-body deviations the pins exposed, fixed 1:1:
unwrap_or_skip fields are absent-or-value, not degrade-to-None --
a present null/wrong-typed title/mimeType (external resource),
accessMode/delayMinutes (provider credit), icon theme (inside
DefaultOnError icons, so the icon list drops) and BrowserTab
title/url/faviconUrl now fail the decode as upstream
serde_with::rust::unwrap_or_skip does; SiteScheduleSuggestion
schedule serializes as null when None (no skip_serializing_none
on that struct). New codex_app_server_wire_codecs (828 lines)
transcribes the small v2/common wire bodies the pins exercise
(user-verification proof/status/enroll/verify/error-details with
older-server Option omission and deny-unknown closed categories,
remote-control clients list/revoke nullable Option rendering,
ConfigReadParams default/skip rules, RequestHeader +
BrowserUseRequirements redacted Debug, ThreadRealtimeStartTransport
existingCall observer default/skip plus the thread/realtime/start
envelope and Thread serialization scope, ModelProviderError
tagged variants/title/Display/JsonSchema oneOf, ClientResponse
Payload untagged serialization with FsReadFileBytes -> FsReadFile,
InterruptConversation JSON-RPC-only, jsonrpc-parts request-id and
serialization-error preservation, and the experimental_api derive
shapes over the registry check fold). ococ overlap registered
only (ococ has no codex app-server MCP/wire surface); nothing
reused.

Remaining shallow pins: 756 (rollout 185, state 267,
app-server-protocol 304).

## Completeness deepening round 12: state projection + rollout
## reverse scan / model context (2026-12-24)

Shallow pins deepened: 42 Registered_semantics cases are now
executable semantic 1:1 pins in
codex_state_rollout_projection_surface_semantics (1,198 lines),
run by codex_protocol_selfcheck (899 -> 942 checks incl. pin
count, all green, dune -j 2), and flipped to Already_pinned:
state delivered_prompt_tests.rs 4, extract.rs tests 16,
model/thread_metadata.rs tests 4 (state Registered_semantics
267 -> 243); rollout reverse_jsonl_scanner_tests.rs 9,
model_context_tests.rs 7, rollout_file_name_tests.rs 1,
maintenance_tests.rs 1 (rollout 185 -> 167). Total
Registered_semantics 756 -> 714. Modelled deltas pin their
observable surface as in prior rounds: typed items fed to the
extract fold (events render through wire JSON internally),
delivered prompts as FunctionCallOutput wire JSON, model-context
records compared through canonical serde wire rendering, the
reverse scanner over an in-memory byte string, Arc guard clones
as a drop count (only the last drop releases), and
current-dir-relative upstream cwd fixtures as the absolute paths
they construct.

Production-body deviations the pins exposed, fixed 1:1: the
delivered-prompt/automation kind match used the snake_case
"tool_result" where the wire kind is camelCase "toolResult", so a
tool-result output could fall through to the legacy automation
sender check; decode_rollout_line degraded a present
non-integer ordinal to None instead of rejecting the line;
PermissionProfile::workspace_write() had no constructor (only
read_only), now transcribed with the template entries (root
read, project-roots/slash_tmp/tmpdir write, default read-only
.git/.agents/.codex/.aws subpaths); the maintenance lock lived
at <home>/rollout-maintenance.lock instead of
<home>/.tmp/rollout-maintenance.lock and POSIX lockf alone gave
no in-process flock semantics (separate opens now conflict via
an in-process held registry, lockf still excludes other
processes, explicit unlock on guard drop even with a duplicated
handle surviving). New production bodies:
codex_state_thread_row_projection (276 lines; ThreadRow ->
ThreadMetadata TryFrom with legacy seconds/millis
disambiguation, unknown-history-mode and section errors,
custom reasoning-effort passthrough, sanitized git origin,
prefer_existing_git_info), codex_rollout_model_context_projection
(194 lines; ModelContextScan, project_mcp_completion fast path
with escaped-key guard, project_for_model_context, missing
MCP arguments rejection), codex_rollout_reverse_jsonl_scanner
(167 lines; 64KiB chunk state machine, frozen prefix end,
oversized-record discarding, blank-line skipping, syntax/EOF
rejection kinds, rollout-line and model-context scan entries).
ococ overlap registered only (ococ has no codex state/rollout
projection surface); nothing reused.

Remaining shallow pins: 714 (rollout 167, state 243,
app-server-protocol 304).

## Completeness deepening round 13: app-server common envelope
## surface (2026-12-24)

Shallow pins deepened: all 63 Registered_semantics cases of
app-server-protocol protocol/common.rs tests are now executable
semantic 1:1 pins in codex_app_server_common_surface_semantics
(646 lines), run by codex_protocol_selfcheck (942 -> 1006 checks
incl. pin count, all green, dune -j 2), and flipped to
Already_pinned in codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 304 -> 241; total
Registered_semantics 714 -> 651). Modelled deltas pin their
observable surface as in prior rounds: typed params/responses
fed as camelCase wire JSON (fields serde skips when false/None
must drop under normalization, defaults fill on decode, unknown
fields dropped), envelopes compared through canonical JSON
equality, absolute-path fixtures as the /tmp paths they
construct, and serde error distinctness where upstream only
asserts the JSONRPCRequest conversion and through-JSON decode
paths agree (required-params omitted vs explicit-null distinct,
optional unit params omitted/null decode and {} does not, trace
dropped).

New production body: codex_app_server_common_envelope_codecs
(1,100 lines) transcribes the common.rs macro arms the tests
exercise -- client/server request, response and notification
envelope definitions (method names, unit/nullable/required
params slots), serialization_scope_expr! arms (global,
global-shared-read, thread, thread-or-path, optional thread,
command-exec process, fuzzy session, fs watch, mcp oauth),
the ExperimentalApi fold (variant reason wins, inspect_params
field/tag reasons for command/exec permissionProfile and login
variants), TryFrom<JSONRPCRequest>, and the v1/v2 payload serde
shapes carried (initialize capabilities skip/default rules,
untagged conversation summary, tagged login/account, section
move required-nullable sectionId, realtime double-option prompt
with legacy handoff-prefix ignored, ThreadStartResponse/Thread
defaults, legacy token-usage threadUsage default, flattened
mode-tagged MCP elicitation, redacted environment bearer token
in Debug, ThreadId plain string, ThreadSortKey snake_case).
Scope-only variants keep params as typed wire; their
method/scope/experimental arms are exact. ococ overlap
registered only (ococ has no codex app-server common envelope
surface); nothing reused.

Remaining shallow pins: 651 (rollout 167, state 243,
app-server-protocol 241).

## Completeness deepening round 14: thread-history surface
## (2026-12-24)

Shallow pins deepened: all 57 Registered_semantics cases of
app-server-protocol protocol/thread_history_tests.rs are now
executable semantic 1:1 pins in
codex_thread_history_surface_semantics (1,263 lines), run by
codex_protocol_selfcheck (1006 -> 1064 checks incl. pin count,
dune -j 2, independent build dir; the pre-existing
compress-rollout check fails under the round TMPDIR and passes
without it, all other checks green either way), and flipped to
Already_pinned in codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 241 -> 184; total
Registered_semantics 651 -> 594). Modelled deltas pin their
observable surface as in prior rounds: core events fed as
snake_case wire JSON, rollout items as {type,payload}
envelopes, turns/items as flat camelCase v2 wire, UUIDv7 id
generators injected deterministically, legacy-event
derivations fed as the wire events they produce, canonical
JSON equality, absent-vs-null asserted where upstream serde
skips.

Production-body deviations the pins exposed, fixed 1:1:
UserInput image/audio references flatten on the wire
({type:image,url|fileId,detail}, {type:audio,url|fileId})
instead of nesting under image/audio, and
has_complete_audio_order recognises the untagged
AudioReference file form {file_id}; agent-message legacy
replay treats moderation:null as absent (was minting an empty
item id), camelizes fileEnvironment/questions, and drops the
serde(skip) intelligentUi field; kind-tagged ExtensionItem
envelopes (no type field) materialize in the builder and in
ThreadItemPayload conversion; ImageGeneration flattens the
untagged GeneratedImageRef (fileId|result), skips
savedPath/savedPathDisplay/inputImages/imageMetadata when
absent/empty and imagegenRequestId always, and passes
image_metadata through un-camelized; McpToolCall omits
mcpAppResourceUri when None (builder and canonical
conversion, which also folds connector/link/app fields into
appContext and drops result is_error); canonical
CollabAgentToolCall drops receiverAgents, camelizes
tool/status and emits prompt/model/reasoningEffort nulls;
ImageView goes through LegacyAppPathString::
with_file_reference (native label or [remote] prefix plus
env:// pathUri owner) in both the builder legacy arm and the
canonical conversion; TurnError codexErrorInfo unit variants
camelize. ococ overlap registered only (ococ has no codex
thread-history surface); nothing reused.

Remaining shallow pins: 594 (rollout 167, state 243,
app-server-protocol 184).

## Completeness deepening round 15: app-server v2 wire surface
## (2026-12-25)

Shallow pins deepened: the first 50 Registered_semantics cases
of app-server-protocol protocol/v2/tests.rs
(managed_hooks_requirements through
command_exec_params_round_trips_env_overrides_and_unsets) are
now executable semantic 1:1 pins in
codex_app_server_v2_surface_semantics (896 lines), run by
codex_protocol_selfcheck (1064 -> 1115 checks incl. pin count,
all green, dune -j 2, independent build dir under the round
TMPDIR), and flipped to Already_pinned in
codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 184 -> 134; total
Registered_semantics 594 -> 544). Modelled deltas pin their
observable surface as in prior rounds: typed values as
normalized camelCase wire JSON, core permission values as
typed records over Codex_path_uri.path_uri, absolute-path
fixtures as the native paths they construct, canonical JSON
equality, absent-vs-null asserted where upstream serde skips
or double-options distinguish (sectionId, section appearance,
process-spawn limits, serviceTier).

New production body: codex_app_server_v2_wire_codecs (1,547
lines) transcribes the v2 wire shapes the tests exercise --
managed-hooks requirements (Interrupt/PreModelRequest/
PostModelRequest/SessionEnd defaults), older-server defaults
(MCP oauth loginId, detect connectors, Turn itemsView=full,
turns-list/resume itemsRevision, legacy Thread section/
environments/originator), background-terminal foreign-path
cwd rendering through LegacyAppPathString, ThreadSource scalar
labels with core conversion, ApprovalsReviewer auto_review
plus guardian_subagent alias, turns/items list params and
pages (untagged opaque/anchor cursor with invalid-shape
rejection, entry timestamps), thread resume params/response,
thread-list cwd untagged filter and sectionId double-option,
thread sections, collab agent state from core AgentStatus,
external-agent-config migration items (MigrationDetails
defaults, memory skip-empty), command/permissions approval
params and responses (RequestPermissionProfile
deny_unknown_fields rejects macos, GrantedPermissionProfile
skip-none, scope default turn, strictAutoReview), the
AdditionalFileSystemPermissions <-> core
FileSystemPermissions conversions (legacy read/write roots
branch, foreign drive/UNC legacy-compatible branch, canonical
special/glob entries with globScanMaxDepth, NonZeroUsize zero
rejection, current_working_directory alias to project_roots,
relative-path localization InvalidInput, \\\\localhost\\share
accepted), permission-profile id strings on thread
start/resume/fork, turn/start and command/exec
(BUILT_IN_PERMISSION_PROFILE_WORKSPACE = ":workspace"),
empty-path-as-none on resume/fork, fs metadata/read/write/
copy/create-directory params and responses, thread shell
command, fs/changed, and command/exec + process/spawn params
(streaming-flag skip-false, disableTimeout/disableOutputCap,
env overrides/unsets, double-option limits). ococ overlap
registered only (ococ has no codex app-server v2 wire
surface); nothing reused.

Remaining shallow pins: 544 (rollout 167, state 243,
app-server-protocol 134, of which v2/tests.rs 117).

## Completeness deepening round 16: app-server v2 exec/policy/MCP surface
## (2026-12-25)

Shallow pins deepened: the next 50 Registered_semantics cases
of app-server-protocol protocol/v2/tests.rs
(command_exec_write_round_trips_close_only_payload through
audio_references_round_trip_through_core_and_json) are now
executable semantic 1:1 pins in
codex_app_server_v2_exec_policy_mcp_surface_semantics
(586 lines), run by codex_protocol_selfcheck (1115 -> 1166
checks incl. pin count, all green, dune -j 2, independent
build dir under the round TMPDIR; the pre-existing
compress-rollout check fails only when the run itself
inherits that TMPDIR and passes without it), and flipped to
Already_pinned in codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 134 -> 84; total
Registered_semantics 544 -> 494). Modelled deltas pin their
observable surface as in prior rounds: typed values as
normalized camelCase wire JSON, core policies as typed
records, the tempdir workspace root as a scratch dir with
.git metadata, canonical JSON equality, absent-vs-null
asserted where upstream serde skips or older-server
defaults fill (process exited drain flag, MCP inventory
Option fields, elicitation _meta).

New production body: codex_app_server_v2_exec_policy_mcp_codecs
(1,433 lines) transcribes the v2 surface the tests exercise
-- command/exec write/terminate/resize/outputDelta and
process writeStdin/resizePty/kill/outputDelta/exited plus
command-execution outputDelta (closeStdin skip-false, stream
enum, terminal size u16), SandboxPolicy v2 wire with legacy
access/readOnlyAccess fullAccess-ignored / restricted
-rejected wording verbatim, try_to_core absolute-root
InvalidInput, core round trips, and the permission-profile
template projection (root read, project_roots write,
slash_tmp/tmpdir unless excluded, writable roots as PathUri
write entries incl. foreign roots, protected metadata
subpaths, legacy template back-conversion), AskForApproval
granular core conversion and experimental marking through
Config (approval_policy nested, approvalsReviewer, apps),
ConfigRequirements (allowedApprovalPolicies nested, marked
fields in declaration order) and ThreadStart/Resume/Fork +
TurnStart params, config-requirements read (allowLocal
defaults true for older servers, foreign PathUri
sqliteHome/logDir/modelCatalogJson validated),
MCP elicitation response <-> rmcp result (_meta rendered
null, dropped back), elicitation request from core
(url/form/openai-form/userVerification, snake_case core to
camelCase v2, _meta always rendered) with the typed
2025-11-25 primitive schema (deny_unknown_fields, untagged
enum/string/number/boolean order, legacy titled enum via
enumNames, BTreeMap properties, integer-schema integral
float bounds rendered as integers while exact i64/u64 and
number spellings keep source text; null/invalid form
schemas rejected), MCP server status inventory (absent
serverInfo/metadata null, older inventory defaults) and
startup-status notification envelope, guardian approval
review (aborted status) and review actions (foreign legacy
cwd verbatim, writeStdin core PathUri <-> legacy spelling
for native/drive/UNC), network requirements (canonical
BTreeMap domains/unixSockets beside legacy lists, all
Option nulls), and audio user-input references through
core (flattened url/fileId, legacy durationMs dropped).

Production-body deviations the pins exposed, fixed 1:1:
core granular approval decode now requires
sandbox_approval/rules/mcp_elicitations (only
skill_approval/request_permissions default) instead of
defaulting every missing flag; command/exec and
process/spawn size is a nested {rows,cols} object instead
of an opaque value; common-envelope ThreadStart/Resume/Fork
experimental_reason now inspects approvalPolicy for the
granular variant. ococ overlap registered only (ococ has
no codex app-server v2 wire surface); nothing reused.

Remaining shallow pins: 494 (rollout 167, state 243,
app-server-protocol 84, of which v2/tests.rs 67).

## Completeness deepening round 17: app-server v2 item/plugin/thread surface
## (2026-12-25)

Shallow pins deepened: all remaining 67 Registered_semantics
cases of app-server-protocol protocol/v2/tests.rs
(answer_moderation_display_contract_is_enforced through
an_undated_live_voice_item) are now executable semantic 1:1
pins in codex_app_server_v2_item_plugin_thread_surface_semantics
(1,063 lines), run by codex_protocol_selfcheck (1166 -> 1234
checks incl. pin count, all green, dune -j 2, TMPDIR workspace
cache; the pre-existing compress-rollout check still passes
only without that TMPDIR at run time), and flipped to
Already_pinned in codex_app_server_protocol_unit_test_registry
(app-server-protocol Registered_semantics 84 -> 17, v2/tests.rs
67 -> 0; total Registered_semantics 494 -> 427). Modelled
deltas as in prior rounds: typed values as normalized
camelCase wire JSON (Option null unless skip_serializing_if,
serde defaults filled, unknown fields dropped), core values
as snake_case wire JSON, canonical JSON equality,
absent-vs-null asserted at serde skip / older-server default
points, absolute-path fixtures as native paths, generated
ThreadIds as fixed UUID strings.

New production bodies:
codex_app_server_v2_item_plugin_codecs (1,091 lines)
transcribes protocol/v2/{item,plugin,shared}.rs plus core
items/display.rs wire surface -- AgentMessageModeration
display contract (version 1, mode/annotation/replacement/
reason shapes, StoredModeration fold: unreadable display
restricts, invalid promptWellbeingResults dropped without
dropping the block), MessageFileEnvironment,
McpToolCallAppContext, ThreadItemPayload normalization for
agentMessage/userMessage/mcpToolCall/subAgentActivity,
HookHandlerMetadata, skills/marketplace/plugin params,
responses, sources, interfaces, share surface and
PluginSummary (availability default + ENABLED alias,
disabledReason other -> unknown), CodexErrorInfo (unit and
structured variants, u16 httpStatusCode, untagged Other
catchall, core snake_case mapping), and DynamicTool
content/response/result custom decode (presence counting,
exactly-one, errorMessage requires success=false) with call
params. codex_app_server_v2_thread_turn_codecs (661 lines)
transcribes protocol/v2/{thread,turn,model,realtime,
feedback}.rs plus core access_programs -- ThreadStart/Fork
responses, instructionSources LegacyAppPathString ->
PathUri fail-open parsing, ThreadSortKey snake_case,
CyberAccessProgram / ModelAccessPrograms both directions
(DaybreakAvailability other -> default, legacy absence,
core unknown-program filtering), TurnEnvironmentParams,
thread/turn start params with multiAgentMode and
cyberAccessProgram validation, ThreadSettingsUpdateParams
(double-option serviceTier), field-level experimental gates
in declaration order (bool only true, Option present
non-null, approvalPolicy only granular), realtime
appendText/start params and ThreadRealtimeItem, tool
request-user-input (isBlocking legacy default true), and
feedback save flatten with native savePath/savedPath
spellings preserved verbatim.

Production-body deviations the pins exposed, fixed 1:1:
event mapping gained v2 <-> core UserInput conversion
(detail null vs skip-none, image/audio url|fileId,
localImage/localAudio, textElements byteRange) and
core_turn_item_to_json (CommandExecution sandbox_type /
executor_environment_id / model_context never on the wire);
thread_item_payload_of_turn_item now converts UserMessage
content and renders clientId null, renders AgentMessage
moderation in app shape with memoryCitation threadIds and
null phase/delivery/questions/fileEnvironment (cwd default
null, no intelligentUi), drops CommandExecution
sandboxType/executorEnvironmentId/modelContext/
interactionInput with cwd PathUri -> LegacyAppPathString
and null pluginId/scriptPath/processId/exitCode, renders
DynamicToolCall namespace/contentItems/success null and
content-item imageUrl/audioUrl camelCase, drops FileChange
autoApproved/stdout/stderr, and gained SubAgentActivity
(null model/reasoningEffort, camelized kind) and WebSearch
(results verbatim, action Option nulls) arms, with
extension webSearch results restored verbatim.
codex_app_server_item_builders shlex quoting now runs the
shlex crate 1.3 chunked strategy search (unquoted_ok is
alphanumerics plus + - . / : @ ] _ -- '=' '%' ',' quote, so
http.extraHeader=X-Trace:example single-quotes; single/
double-quoted byte exclusions and leading-^ chunking)
instead of the Python shlex safe set with whole-token
double-quoting; the round-9 selfcheck expectation for the
mixed-quote token was corrected to the crate's chunked
output. ococ overlap registered only (ococ has no codex
app-server v2 wire surface); nothing reused.

Remaining shallow pins: 427 (rollout 167, state 243,
app-server-protocol 17, of which export.rs 9,
schema_fixtures_tests.rs 6, schema_fixtures.rs 2;
v2/tests.rs 0).

## Round 18 (2026-12-25): app-server-protocol complete + rollout session index / metadata / images

46 shallow pins converted to executable semantic 1:1 pins
(selfcheck 1234 -> 1282 checks, all passing, built and run
with TMPDIR=~/workspace/.tmp-cache, dune -j 2):

- `codex_app_server_export_schema_surface_semantics.ml`
  (319 lines, 17 pins): all remaining app-server-protocol
  pins -- export.rs 9 (optional-nullable TS scan over the
  stable archive, experimental TS retention, bundle ref
  rewriting, flat v2 bundle, three experimental TS field
  filter shapes, stable JSON experimental filtering,
  experimental remote-control JSON) and schema_fixtures
  8 (canonicalize_json string/ref array sorting, TS/JSON
  fixture trees vs generated/archive trees by path + byte
  length + canonical JSON, stable/experimental precomputed
  exports, DynamicToolCallResponse contentItems branch,
  env writer contract). Golden verdicts in
  codex_export_goldens_number_rendering strengthened to the
  full upstream assertion sets (exact ref targets, flat
  titles/methods, mock + remote-control surfaces).
  Modelled delta: export generation is cfg(test)-only
  upstream; generated trees are the precomputed archive
  trees cross-checked against the fixture registry and
  generated schema documents; the ignored env writer is
  pinned at its env contract only.
- `codex_rollout_session_metadata_image_surface_semantics.ml`
  (1120 lines, 29 pins): session_index_tests.rs 15,
  metadata_tests.rs 9, images_tests.rs 5, completing those
  three files. Modelled deltas: async/tokio surfaces are
  their synchronous bodies (running index mutation owns
  its lock to completion -- pinned with a forked lock
  holder, exact timeout wording, no write on timeout;
  queued cancelled update never runs; backfill lease at
  its expiry boundary instead of sleeping), fixed UUIDs
  for generated ThreadIds, typed items as rollout item
  JSON, Arc sharing as shared string value, compacted
  replay sidecar in occx replacement_history_metadata
  shape.

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- codex_rollout_filesystem: session index lock timeout
  10s -> 30s with upstream wording; append under lock no
  longer creates codex_home; strict SessionIndexEntry
  shape (all fields + UUID id, unknown fields ignored);
  reverse-scan lookup (newest first, blank/malformed
  skipped, unterminated EOF record delivered);
  stream_thread_ids_from_end_by_name latest-name-per-id
  semantics; remove_thread_name_entries absent-home no-op,
  rewrite only on match, other lines verbatim incl.
  malformed, same-dir temp + permissions + rename;
  find_thread_names_by_ids latest non-empty trimmed name
  wins (was earliest-wins untrimmed); executable
  find_thread_meta_candidates_by_name_str /
  find_thread_meta_by_name_str (skip unsaved/partial,
  rename/historical-name, attached_thread drop, source +
  provider filter before mtime ranking); image dimension
  hints (zero -> None), per-representation slot digest,
  whole-line envelope encode/decode authorizing typed
  slots only.
- codex_state_db: normalize_cwd_for_state_db canonicalizes
  via realpath with spelling fallback; forked_from_ordinal_
  exclusive logical-parent vs reverted-rollout table;
  prefer_existing_git_info / prefer_existing_explicit_title;
  extract_metadata_from_rollout_outcome (empty/missing-
  builder wording, inherited parent meta does not redefine
  creator, latest memory_mode, parse error count, mtime
  updated/recency); try_claim_backfill lease semantics;
  set/get_thread_memory_mode; executable backfill_sessions
  (watermark resume, batch checkpoints, archived_at,
  memory-mode restore only for missing/legacy rows,
  failures counted not fatal); upsert_thread no longer
  overwrites memory_mode on conflict; externalize/hydrate
  rollout images over item JSON (typed slots only, strict
  base64, 64MiB record budget, distinct digests stored
  once, dimensions probed, publish after commit; hydrate
  digest-verifies stored bytes, malformed required
  reference errors, malformed/corrupt replay falls back,
  missing payloads become unavailable replacements).
- codex_precomputed_payload: comment corrected -- unset
  experimental env is an error, not a stable default.

ococ overlap registered only (ococ has no codex
app-server export, rollout session-index/metadata/image
surface); nothing reused.

Remaining shallow pins: 381 (rollout 138, state 243,
app-server-protocol 0).

## Round 19 (2026-12-25): rollout listing / search / writer lock / reference index

44 shallow pins converted to executable semantic 1:1 pins
(selfcheck 1282 -> 1328 checks, all passing, built and run
with TMPDIR=~/workspace/.tmp-cache, dune -j 2), completing
rollout/src/tests.rs (26), search_tests.rs (7),
writer_lock_tests.rs (3) and rollout_reference_index_tests.rs
(8):

- `codex_rollout_thread_listing.ml` (574 lines, production):
  get_threads[_in_root] nested-layout bodies (created
  visitor reverse-chronological walk with anchor/scan-cap
  early stop, updated/recency collect-then-sort by mtime),
  read_thread_item_from_rollout, read_head_for_summary over
  a path (base_instructions defaults null, harness metadata
  omitted), find_thread_path_by_id_str[_in_subdir] DB-first
  flow with read-repair (stale/mismatched DB paths fall back
  without stealing the row, missing row rebuilt, unverified
  existing path is last resort, custom filename accepted),
  find_rollout_path_by_rollout_id[_excluding],
  find_rollout_paths_by_rollout_ids, prefetch_sibling_
  rollout_paths (first match wins for duplicate IDs).
- `codex_rollout_search.ml` (615 lines, production):
  RolloutSnippetMatcher (lazy compile-once pair of
  case-insensitive literal patterns, open-before-compile
  error priority, decoded-text snippets with 48/96-char
  context), compressed scan (broken archives swallowed,
  oversized query yields empty), ripgrep streaming
  (NUL records, candidates reported before exit, bounded
  progress queue drops instead of stalling, cancellation
  kills and reaps, exit-1 discards partial paths) with
  plain-scan fallback when ripgrep is missing, and the
  compressed rescan that finds archives published while
  ripgrep ran.
- `codex_rollout_writer_lock.ml` (326 lines, production):
  WriterLockCoordinator/Guard (first-acquisition stale
  sweep under exclusive coordination, WouldBlock competing
  owner, shared-coordination overlap, guard release leaves
  the file when coordination is busy, publication probe
  skips live writers and holds coordination, bounded wait
  TimedOut wording verbatim).
- `codex_rollout_reference_index.ml` (216 lines,
  production): scan/scan_unarchived/filtered scans
  (active duplicate wins without double counting,
  compressed siblings hidden by plain files, filename
  nomination vs metadata ownership, self history_base not
  a reference).
- Pins: `codex_rollout_thread_listing_surface_semantics.ml`
  (952 lines, 26) and
  `codex_rollout_search_lock_reference_surface_semantics.ml`
  (652 lines, 18). Modelled deltas: async is its synchronous
  body (streaming interleavings observed through the
  progress observer; cancellation is a polled flag),
  flock is an in-process registry plus lockf, guard drop
  is explicit release, the 30s coordination wait is
  exercised at a shortened bound, generated UUIDs are
  fixed from_u128 values.

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- codex_protocol_types: task_complete with a known struct
  codex_error_info variant but malformed payload
  (active_turn_not_steerable with unknown turn_kind) is a
  hard decode error; unknown future tags still decode to
  Other so terminal records stay readable.
- codex_rollout_thread_list: head-summary decode accepts
  the numeric inner event tag 20 as user_message (and the
  escaped outer tag), scanning past the head limit.
- codex_rollout_filesystem: compress_rollout_file no
  longer reports "rollout changed during compression"
  when only ctime moved (own read under relatime/overlay
  metacopy); len/mtime/perm changes still abort. This
  was a pre-existing intermittent selfcheck failure.

ococ overlap registered only (ococ has no codex rollout
listing/search/writer-lock/reference-index surface);
nothing reused.

Remaining shallow pins: 337 (rollout 94, state 243,
app-server-protocol 0).

## Round 20 (2026-12-25): state goals / logs / queued items

51 shallow pins converted to executable semantic 1:1 pins
(selfcheck 1328 -> 1380 checks incl. pin-count, all passing,
built and run with TMPDIR=~/workspace/.tmp-cache, dune -j 2,
own build dir build-protocol-r20), completing
runtime/goals.rs (21), runtime/logs.rs (23) and
runtime/queued_items_tests.rs (7):

- `codex_state_goals_logs_queue_runtime.ml` (691 lines,
  production): executable runtime running the earlier rounds'
  exact SQL plans (workers goals/logs, record-stores queue)
  verbatim against the real goals/logs/queue/state SQLite
  databases -- get/replace-snapshot (+deferral)/replace/insert
  (complete-only)/update (four status/budget arms,
  expected-goal guard)/pause/usage-limit/delete/account usage
  (four accounting modes, Unchanged/Updated), insert_logs with
  same-transaction partition pruning (thread, threadless
  process, threadless null-process; 10MiB/1000-row caps),
  query_logs/max_log_id, feedback logs CTE (latest-process
  threadless merge, reported-thread hook timings, SQL +
  whole-line byte caps) with RFC3339-micros formatting, queue
  change_version/changes_since/enqueue (limit guard errors)/
  list_page/update/delete/reorder (exact-set validation)/
  delete_thread_queue, and delete_threads_strict cross-database
  ordering returning thread rows deleted. Modelled deltas:
  async is its synchronous body (concurrent calls sequential,
  each statement still atomic in SQLite); prune precheck queries
  omitted (pure optimization, prune is a no-op under the caps);
  change_version reads PRAGMA data_version on a fresh CLI
  connection per call.
- Pins: `codex_state_goals_logs_queue_surface_semantics.ml`
  (1,285 lines, 51). Old-schema cases apply only the first
  embedded migration with its _sqlx_migrations row, mirroring
  upstream's truncated migrator.

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- codex_state_db init_db never ran connection initialization:
  fresh databases kept auto_vacuum=0/journal=delete. Now empty
  databases adopt WAL + incremental auto_vacuum before
  migrations (memoized per path; vanished/empty files
  re-initialize), existing settings preserved.
- codex_state_db goals: pause clobbered terminal statuses and
  usage-limit missed budget-limited goals (now the
  update_active_thread_goal_status guard, no-match = None);
  update applied the requested status unconditionally (now the
  four CASE arms: budget-limited preserved under pause/block,
  over-budget activation stays budget-limited, budget lowering
  stops active goals); accounting charged every status (now
  ActiveOnly: active/budget-limited only, deltas clamp at
  zero); snapshot insert now records the continuation deferral
  in the same transaction and preserves created_at_ms.
- codex_state_db logs: insert_logs never pruned (now the three
  partition prunes in the insert transaction); query default
  was descending with a 1000-row cap and ts ordering (now
  LogQuery::default ascending, id order, limit only when set);
  search was LIKE (now INSTR substring), module/file filters
  lacked the substring wildcards, include_threadless alone
  produced no filter; query_feedback_logs returned raw bodies
  for one thread (now query_feedback_logs_for_threads with the
  upstream CTE, hook-timing filter, byte caps and formatted
  lines; format_feedback_log_line/render_timestamp_rfc3339_
  micros live here, the runtime aliases them).

ococ overlap registered only (ococ has no codex state
goals/logs/queue surface); nothing reused.

Remaining shallow pins: 286 (rollout 94, state 192,
app-server-protocol 0).

## Round 21 (2026-12-25): rollout compression / reader / persistence metrics

46 shallow pins converted to executable semantic 1:1 pins
(selfcheck 1380 -> 1427 checks incl. pin-count, all passing,
built and run with TMPDIR=~/workspace/.tmp-cache, dune -j 2,
own build dir build-protocol-r21), completing
compression_tests.rs (31), compression/blocking_reader_tests.rs
(2), compression/read_diagnostics_tests.rs (1),
seekable_reader_tests.rs (4) and persistence_metrics_tests.rs
(8):

- `codex_rollout_compression_reader.ml` (production, new):
  RolloutLineReader over plain/compressed representations
  (per-line UTF-8, decoded-byte bound incl. delimiters with
  FileTooLarge probe, custom-attachment exact-file rule),
  blocking scan_lines with before/after-pull cancellation
  (in-flight record discarded, stop before next record),
  load_rollout_items / get_rollout_history /
  materialize_for_resume, DiagnosticDecoder (partial decoded
  bytes delivered before the UnexpectedEof, FailureDetails
  compressed/first-frame/decoded bytes + file_changed against
  the opened metadata), seekable reader + rollout_contains_
  prefix with cancellation checked in 64KiB chunks over both
  compressed input (skippable frames) and decoded output,
  snapshot reads surviving representation replacement.
- Pins: `codex_rollout_compression_metrics_surface_semantics.ml`
  (46). Modelled deltas: async is its synchronous body,
  cancellation/abort is a polled flag (interrupted worker
  cancelled at publication with a shortened coordination
  wait, completion observed on the immediate retry, marker
  state restored to upstream's absent), parallel jobs run
  sequentially, generated UUIDs are fixed from_u128 values,
  the two macOS-only ACL cases are modelled on Linux by
  mode/ownership/mtime preservation and a deletion-protected
  directory owned by nobody (pin process is root).

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- Whole-file line reads made metadata/preview/search fail on
  an invalid-UTF8 tail past the header/match: read_session_
  meta_line now has upstream head semantics (blank/malformed/
  event pre-header lines skipped, response/inter-agent/image
  reference before header and unknown history_mode hard
  errors with verbatim wording, empty-rollout error), thread
  summary and snippet search stream line by line, and stream
  errors surface only before a match (InvalidData kind).
- Compression worker compressed unreadable-metadata rollouts,
  opened fresh files, counted compressed files as scanned,
  only cleaned locked-prefix stale temps, and never took
  writer publication coordination: now cold candidates are
  metadata-validated first (unreadable skipped without
  blocking others), fresh files are never opened (atime
  preserved), compressed representations are not candidates,
  stale-temp cleanup is locked-prefix at any age plus any
  *.tmp after 6h (live materialization temps survive),
  publication goes through WriterLockCoordinator (busy/
  cancelled leaves plain intact, interrupted pass publishes
  no run marker), and temp-creation IO failures are a failed
  outcome instead of an escaping exception.
- Persistence policy/metrics: should_persist ignored the
  event table (item_completed/review-mode legacy-vs-paginated,
  transient events), measure_and_filter never projected
  (command-output/MCP truncation caps) and reported bare wire
  types, and turn post-filter totals counted dropped items.
  Now persisted_rollout_item applies policy.rs, type labels
  are response.*/event.item_completed.*/event.turn_*, and
  turn totals count kept items only post-filter.
- Filename lookup dropped compressed candidates:
  parse_rollout_file_name now parses the .jsonl.zst physical
  name to the same rollout file name, so find_thread_path_
  by_id / find_rollout_path(s)_by_rollout_id resolve
  compressed, plain-wins, archived and missing cases and
  still ignore compression temps.

ococ overlap registered only (ococ has no codex rollout
compression/reader/persistence-metrics surface); nothing
reused.

Remaining shallow pins: 240 (rollout 48, state 192,
app-server-protocol 0).

## Round 22 (2026-12-25) — rollout recorder + state_db

Converted the last 48 rollout shallow pins to executable
semantic pins, completing the rollout crate:
recorder_tests.rs (40) and state_db_tests.rs (8). New
production body `codex_rollout_recorder.ml` (1961 lines):
writer state (deferred creation, pending retry suffix popped
only after successful append, one reopen+retry recovery,
realtime fsync + directory sync), recorder create/resume,
open_log_file/open_rollout_for_append (materialize, mtime
refresh, newline termination), image owner/home resolution
with the local-writer externalization gate, load/hydrate
(canonical first session_meta, ghost-snapshot strip,
envelope decode then owner-checked hydrate, unavailable
store replaces references), state runtime handle with
backfill gate (poll/lease/timeout), list_threads_db over the
exact upstream SQL plan with stale-path refill, and the
list_threads DB-fallback orchestration (state-db-only error,
search repair, metadata overlay, archived listing).
Pins: `codex_rollout_recorder_surface_semantics.ml` (30,
writer/load/image) and
`codex_rollout_state_db_surface_semantics.ml` (18, list
orchestration + state_db), named by upstream test fns.
Modelled deltas: async is its synchronous body (writer
commands in call order), backfill poll/timeout are
parameters defaulting to upstream 1s/30s with cfg(test)-style
shortened bounds in pins, a closed runtime handle models a
closed pool, git-info collect-on-write is Captured None
unless supplied, the macOS ACL case is modelled on Linux
materialize+append, generated UUIDs are fixed from_u128
values. Selfcheck 1427 -> 1477, all passing.

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- Ordinal u64: decode/render now unsigned wrapping
  (-1 = u64::MAX round-trips), ordinal_state_for_rollout
  validates the first record, reverse-scans paginated
  tails, errors on missing ordinal and on incomplete
  subagent inherited prefixes with verbatim wording.
- Image DB path was <sqlite_home>/rollout_images_1.sqlite;
  upstream is <codex_home>/rollout-images/images_1.sqlite.
  Hydrate store-load failure now marks the digest
  unavailable instead of failing the load.
- reconcile_rollout rewritten to reconcile_rollout_from_
  disk (different-path guard, prefer existing git/title,
  name-index seeding, archived_only flag sync, memory_mode
  restore only for missing/legacy rows); backfill takes
  sqlite_home separately from the scan home.
- Archived listing ignored the flat layout and dropped
  preview-less threads; read_repair_rollout_path now
  repairs moved archives under the writer lock with the
  exact guarded UPDATE.
- read_session_meta_line treated any in-payload image
  reference string before the header as a hard error;
  decode discards untrusted references, so only a valid
  envelope images entry pointing at a typed slot counts.
- Load path never decoded the images envelope, so stored
  references stayed fallback placeholders and hydrate was
  a no-op; load_stored_items now envelope-decodes before
  item decode.

ococ overlap registered only (ococ has no codex rollout
recorder/state-db surface); nothing reused.

Remaining shallow pins: 192 (rollout 0, state 192,
app-server-protocol 0).

## Round 23 (2026-12-25) — state memories + memory versions

Converted 40 shallow pins to executable semantic pins,
completing runtime/memories.rs (39) and
runtime/memory_versions_tests.rs (1). Pins:
`codex_state_memories_surface_semantics.ml` (1,149 lines, 40),
named by upstream test fns, over the real state/memories
SQLite databases: stage1 claim up-to-date/stale-steal/
concurrent conflict/running cap, startup claim age/idle/
current-thread filters, scan-limit bound before memory
probes, disabled-memory skip, global running cap (54 of 64
with 10 pre-running), two full 64 batches across startup
passes, clear preserving thread memory modes, delete_thread
removing a selected output and enqueueing phase2, no-output
success skipping/enqueueing phase2, retry exhaustion not
blocking a newer watermark, phase2 cooldown/retry-exhausted
claim, latest/empty/paginated-polluted listing, phase2 input
selection current ranking/polluted exclusion/regenerated
rows/refresh ranking/usage priority/stale-used window/
recent-update preference, polluted enqueue (transition and
already-polluted), selected-snapshot timestamp/exactness,
usage recording, retention prune (stale unselected only,
batch limit), succeed-enqueues, phase2 single runner/
missing-row creation/stale-lease takeover, enqueue watermark
monotonicity, unowned failure fallback, and v1/v2 version
isolation across delete/clear without losing threads.
Modelled deltas: async is its synchronous body (concurrent
claims sequential, each statement atomic in SQLite), fixed
stable thread ids, direct SQL mirrors the upstream tests'
own setup/assertion queries. Selfcheck 1477 -> 1518, all
passing (built and run with TMPDIR=~/workspace/.tmp-cache,
dune -j 2, own build dir _build-protocol-r23).

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- Versioned memory stores had no claim/succeed/list surface:
  try_claim_stage1_job / mark_stage1_job_succeeded /
  list_stage1_outputs_for_global only ever opened the v1
  memories DB, and mark_stage1_job_succeeded enqueued the
  phase2 consolidation into v1 regardless of store. Now the
  three are kind-parameterized (_in) with v1 wrappers keeping
  the old signatures, *_for_version entry points over
  memories_db_kind_for_version, memories_for_version lazily
  creating the v2 store (absent before first use), and the
  phase2 enqueue lands in the same store that succeeded.
- clear_memory_data_in_sqlite_home (runtime.rs) was absent:
  now clears every existing version store under the sqlite
  home without creating one and reports whether anything was
  cleared.

ococ overlap registered only (ococ has no codex state
memories surface); nothing reused.

Remaining shallow pins: 152 (rollout 0, state 152,
app-server-protocol 0).

## Round 24 (2026-12-25) — state threads + projects

Converted 41 shallow pins to executable semantic pins,
completing runtime/threads.rs (31) and
runtime/projects_tests.rs (10). New production body
`codex_state_threads_projects_runtime.ml` (1,125 lines):
executable StateRuntime handle (updated/recency timestamp
high-water marks restored from stored maxima, allocation via
the workers plan arithmetic) running the earlier rounds' exact
SQL plans verbatim against the real state SQLite database --
get/mark-paginated/preview/spawn edges (children/descendants,
status filters), list_threads/by_parent/by_relation with
section/project/cwd/source/provider/included-ids filters and
keyset anchors (section-position included), exact-title and
thread-id listings, upsert (creation/observed memory mode,
one-way paginated history, git/originator COALESCE, preview
preserve, recency-preserving conflict arm) and
insert-if-absent with spawn-edge-from-source, touches
(updated/recency monotonic, allocated recency), token usage
guard, git-info update/clear, apply_rollout_items (existing-row
fold base, prefer-existing git, override/mtime updated_at,
session_meta memory-mode restore), mark archived/unarchived,
delete orchestration, and the full projects surface
(thread_has_project, set_thread_project, list with
position/recency cursors incl. nulls and roots hydration,
get/by-idempotency-key, create with idempotency replay and
unknown-thread rejection, update preserving omitted fields,
move with no-op timestamp, delete clearing assignments).
EXPLAIN QUERY PLAN helpers expose the exact list statements so
the upstream index assertions (section recency/position,
included-ids primary-key, cwd/visible/interactive/archive
indexes, spawn parent index, project recency covering index)
run against the real schema. Pins:
`codex_state_threads_projects_surface_semantics.ml` (1,930
lines, 41), named by upstream test fns. Modelled deltas: async
is its synchronous body (concurrent writers sequential, each
statement atomic in SQLite), a closed diagnostic-logs pool is
a handle flag failing delete before any state is touched,
generated UUIDs are fixed stable ids except where upstream
mints, and the system sqlite3 (3.45.1) words the tie-sort plan
TEMP B-TREE FOR RIGHT PART OF ORDER BY where upstream's
bundled SQLite says LAST TERM (same plan, pin accepts either).
Selfcheck 1518 -> 1560, all passing (built and run with
TMPDIR=~/workspace/.tmp-cache, dune -j 2, own build dir
_build-protocol-r24).

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- The runtime threads/projects surface had no executable body:
  only SQL plans (workers/record-stores) and Db.upsert_thread,
  whose conflict arm diverges from runtime upsert (preserves
  title/name, overwrites recency and history_mode). The new
  runtime executes the upstream plans verbatim; Db.upsert_thread
  remains the projection writer for reconcile/backfill.
- EXPLAIN QUERY PLAN through the sqlite3-CLI engine returned
  the CLI's tree formatting, not rows: run_explain now sets
  .explain off so detail rows arrive in quote mode.

ococ overlap registered only (ococ has no codex state
threads/projects surface); nothing reused.

Remaining shallow pins: 111 (rollout 0, state 111,
app-server-protocol 0).

## Round 25 (2026-12-25) — state record stores + recovery

Converted 40 shallow pins to executable semantic pins,
completing runtime/thread_attachments_tests.rs (9),
runtime/thread_section_order_tests.rs (5),
runtime/thread_sections_tests.rs (2),
runtime/thread_read_state_tests.rs (2),
runtime/external_agent_config_imports_tests.rs (2),
runtime/guardian_feedback_tests.rs (2),
runtime/model_ids_tests.rs (2),
runtime/thread_metadata_tests.rs (1), the runtime/remote_
control.rs tests (3), the runtime/backfill.rs tests (4),
runtime/recovery_tests.rs (5) and the telemetry.rs test (1),
plus runtime.rs open_state_sqlite_tolerates_newer_applied_
migrations and init_restores_independent_thread_timestamp_
maxima (2 of its 4; integrity-check interruption and init-
phase telemetry remain). New production body
`codex_state_record_stores_runtime.ml` (1,328 lines): the
record-store runtime over the round-24 handle executing the
earlier rounds' exact SQL plans verbatim -- attachment
copy/add/remove/list/reverse-lookup (identity validation,
capacity, keyset + owner cursors), section create/rename/
delete/get/list/ordering and move (upstream check order,
midpoint positions, renumber-on-exhaustion), read-state
publish/compare-and-swap, remote-control enrollment CRUD,
external-agent import history, guardian feedback retention,
model-facing IDs (BLAKE3 Feistel generator, memory + SQLite
stores, fork/initialize) and batched get_threads, plus
recovery backup collection scope, typed RuntimeDbInitError
corruption classification and init open order (state, logs,
goals, memories, queue). Pins:
`codex_state_record_stores_surface_semantics.ml` (1,514
lines, 40), named by upstream test fns. Modelled deltas:
async is its synchronous body (concurrent writers sequential,
each statement atomic in SQLite, Immediate plans one
transaction script), the backup report is a process-local
scope ref instead of a tokio task-local, the backfill
writer-slot holder is a sqlite3 CLI child holding BEGIN
IMMEDIATE, and generated UUIDs/seeds stay minted where
upstream mints. Selfcheck wiring +41 checks (40 pins + pin
count; 1560 -> 1601 expected). Per round instruction dune
was NOT run: changed files were parse-checked only
(ocamlc -stop-after parsing), so build/selfcheck results are
still owed by the coordinator.

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- Backfill (codex_state_db): get/mark/checkpoint/claim never
  ensured the singleton row (a deleted row read back as a
  fabricated default and updates no-opped), try_claim was
  check-then-update instead of the single guarded UPDATE,
  and mark_backfill_complete overwrote last_watermark with
  None instead of COALESCE. Now ensure_backfill_state_row
  (existence probe first, so a held writer slot never blocks
  the read) precedes every operation, claim is the guarded
  UPDATE with rows_affected = 1, complete COALESCEs, and an
  unknown stored status is the upstream parse error.
- Guardian feedback record was bound as TEXT; upstream binds
  Vec<u8> as BLOB, so length(record) in the retention delete
  counted characters, not bytes. Stores gains Bind_blob
  (x'<hex>') and the guardian plan uses it; list decodes the
  quote-mode X'<hex>' cell.
- Attachment cursor parsing accepted a non-UUID thread_id
  segment; upstream parses both ids. Move-to-section
  validation rejected self-moves before thread/section
  existence; upstream checks section-less anchor, thread
  existence (missing = false), section registration, then
  self-move, then anchor membership -- the runtime body now
  runs that order and the plan validation only keeps the
  pre-transaction check.
- Thread row decoding never failed on out-of-range
  timestamps: created_at_ms = i64::MAX read back as a wrapped
  date, so get_thread succeeded where upstream errors and
  get_threads could not skip the row. legacy_millis is now
  saturating and get/list/find validate created/updated/
  recency/section-entry millis and archived_at seconds
  against chrono's DateTime range with upstream wording.

ococ overlap registered only (ococ has no codex state
record-store surface); nothing reused.

Remaining shallow pins: 71 (rollout 0, state 71,
app-server-protocol 0): sqlite_tests 13, migrations_tests
12, sqlite/validation_tests 8, sqlite/rollout_images_tests
8, runtime/logs_maintenance_tests 7, log_db 6,
sqlite/retry_tests 4, log_write_telemetry_tests 3,
sqlite/private_tests 2, sqlite/nfs_tests 2,
runtime/reclamation_tests 2, runtime.rs 2,
log_db_filter_tests 1, log_db_failure_tests 1.

## Round 26 (2026-12-25) — state sqlite/migrations/validation/images/log surface

Converted the last 71 shallow pins to executable semantic
pins: sqlite_tests 13, migrations_tests 12,
sqlite/validation_tests 8, sqlite/rollout_images_tests 8,
runtime/logs_maintenance_tests 7, log_db 6,
sqlite/retry_tests 4, log_write_telemetry_tests 3,
sqlite/private_tests 2, sqlite/nfs_tests 2,
runtime/reclamation_tests 2, runtime.rs 2
(integrity-check interruption, init-phase telemetry),
log_db_filter_tests 1, log_db_failure_tests 1. New
production bodies: `codex_state_sqlite_runtime.ml` (1,837
lines: SqliteConfig clones/probes/logs-dir lock, pools,
quick-check manager, integrity check, NFS migration +
prepare_database, migrators, runtime DB open with
backup-and-rebuild recovery, private path + rollout image
DB) and `codex_state_log_reclamation_runtime.ml` (782
lines: StateRuntime::init, logs maintenance, reclamation
worker, log sink, busy-retry queue store). Pins:
`codex_state_sqlite_migrations_surface_semantics.ml`
(1,212 lines, 25),
`codex_state_sqlite_validation_images_surface_semantics.ml`
(960 lines, 24),
`codex_state_log_maintenance_surface_semantics.ml`
(1,019 lines, 22), named by upstream test fns, each pin
removing its temp homes before the next runs (/tmp is a
512MB tmpfs; reclamation fixtures are ~140MB per database).
Registry: the 71 Registered_semantics state cases flipped
to Already_pinned (0 remaining). Selfcheck wiring +74
checks (71 pins + 3 pin counts; 1601 -> 1675 expected).
Modelled deltas: async is its synchronous body (concurrent
openers/checks/writers sequential, in-flight and cancelled
quick checks are the begin/finish split with the attempt
recorded before validation), pools are options plus an
in-process registry (an active pool blocks NFS migration),
connections are sqlite3 CLI children / held sessions,
quick-check and integrity budgets are polled deadlines
(findings retained, healthy past deadline is
Incomplete/TimedOut), periodic maintenance / flush
interval / reclamation are explicit tick/visit calls (the
startup logs sweep still runs inside init), the queue
retry competing writer releases from the
after-failed-attempt hook (upstream after_release), macOS
ACLs are an in-process registry whose entries follow file
identity across the backup rename and inherit from
ancestor directories, the Windows junction is a symlink
alias whose removal the guarded resolved path survives,
and release/drop is explicit with refcounts modelling
clone sharing. Per round instruction dune and git were
NOT run. Verification instead: every library module
type-checked with ocamlc into a scratch dir (dependency
order via ocamldep -sort), and the 71 pins linked as a
dependency-closure runner and executed against real
SQLite files: 71/71 pass (TMPDIR on disk; the full
selfcheck binary still owed by the coordinator, and its
module-init evaluation of all rounds' pins needs the same
temp-space care).

Production deviations found by the pins and fixed in the
production bodies (not the pins):

- Journal-mode cache was path-only: NFS migration and
  corruption rebuild replace the file at the same path with
  a different inode/journal, and the stale WAL entry made
  RequireDelete opens of the migrated DELETE database
  fail. The cache is now keyed by (dev, ino, header WAL
  bytes 18/19); init_db memoization likewise keys on file
  identity so a replaced file re-initializes.
- initialize_connection set auto_vacuum unconditionally on
  empty databases and synchronous NORMAL for any WAL init.
  It now probes empty/page_count/auto_vacuum in one query:
  synchronous pre-step only for fresh WAL (page_count 0),
  auto_vacuum only when still NONE (partial initialization
  keeps its choice), journal pragma only on empty schema,
  existing settings preserved even under a writer lock.
- Migrations were a single fixed runner. Generalized to
  migrator lists (through/before/opposite-line-endings/
  released-binary): _sqlx_migrations DDL only when the
  table is absent (current-schema reopen under a writer
  reservation reads only), strict migrators reject unknown
  applied versions (VersionMissing wording), dirty rows
  error before opposite-ending checksum acceptance can
  hide them, recency applied as v38 renumbers to 39
  preserving its (possibly opposite-ending) checksum, and
  inserted checksums hash the migrator's own SQL.
- NFS needs_migration was exists-and-is-NFS; upstream
  inspects header bytes 18/19 (2 = WAL) and still needs
  migration when the source is missing but a WAL backup
  or staged delete.sqlite remains. Managed migration of
  an already-DELETE database no longer demands exclusive
  access (an active writer reservation does not block the
  open), the replacement access check runs after the
  replacement copy exists, and the staged DELETE
  validation runs after the copy session closes.
- Rollout image store used ON CONFLICT DO NOTHING, so
  re-storing never repaired corrupted bytes; upstream
  DO UPDATE ... WHERE bytes differ. Private-path opens
  now report NotFound for missing directory/file (so
  open_for_deletion on a missing DB is None and creates
  nothing) and pin the resolved path.
- Logs maintenance prune did not exist as a body: added
  retention 10 days / 64MiB budget, delete ts <
  now-retention, occupied bytes (page_count -
  freelist_count) * page_size, halving retention (floor
  1s), with a busy-timeout parameter so the legacy
  cleanup pool (busy_timeout 0) never blocks current
  cleanup. Reclamation ignored the journal/auto-vacuum/
  25%-free gates and the pages/10 reserve arm; the pass
  now implements WAL + incremental only, >= 64MiB and
  >= 25% free, reserve max(16MiB, page_count/10), batch
  64 / pass 1024, PASSIVE checkpoint completion, 5ms
  between batches, data_version contention, and
  deadline/shutdown polling between batches.
- Log default filter was an invented table (codex_* INFO,
  else WARN); replaced with the upstream noisy-target
  table verbatim (default TRACE, longest-prefix match,
  OFF rank 0), and the sink guards now match upstream
  exactly (sqlx::/sqlx_core::/sqlx_sqlite:: only so
  sqlx_application is retained, opentelemetry_sdk INFO
  retained while TRACE/DEBUG drop, h2 ping-pong warning
  dropped by message prefix under any h2:: target).
  Flush diagnostics quote the bounded error
  (error="constraint"), and flush() waits for queue
  capacity before enqueueing its command.
- Held sqlite sessions: PRAGMA synchronous=<mode> echoes
  its value before the ready marker, so the first command
  output carried the marker (validate_delete_database
  read "occx-session-ready\ndelete" and rejected every
  migration); the opener now consumes through the marker.
  A session child exiting early killed the process with
  SIGPIPE on the next write; SIGPIPE is ignored and the
  write failure surfaces as an Error. copy_file now
  preserves the source mode (fs::copy semantics; a copied
  hot journal stays 0600 and passes the private check).
- Corruption classification missed SQLITE_CORRUPT schema
  damage ("malformed database schema ... invalid
  rootpage (11)"), so a rootpage-corrupted database
  counted as Incomplete instead of CorruptedNeedsFixed.

ococ overlap registered only (ococ has no codex state
sqlite/migration/log surface); nothing reused.

Remaining shallow pins: 0 (rollout 0, state 0,
app-server-protocol 0).

## Round 27 (2026-12-25) — attribute / impl / field layer census + absent-name surface

Shallow pins were already 0, so this round audited the next
layer down: pub type/trait/alias/const/static declarations,
trait + inherent impl blocks, derive/serde/ts/schemars/cfg_attr
attributes, and pub fields across the owned crates (protocol,
history, rollout, state, app-server-protocol, prompts, and the
named utils subcrates).  Lexical census at 52baeae
(`codex_attribute_impl_field_census.ml`): 1,301 pub structs,
504 enums, 13 traits, 23 type aliases, 164 consts, 7 statics,
393 trait impls, 344 inherent impls, 1,826 derive attrs, 2,846
serde attrs, 2,296 ts attrs, 141 schemars attrs, 1 cfg_attr,
4,544 pub fields.  Of those declarations, 180 names occurred
nowhere as an identifier in occx/lib/protocol at round start
(b21ce32b): 71 structs, 30 enums, 58 consts, 9 type aliases,
6 traits, 6 statics.  Absent is an upper bound (several were
bodied under prefixed/inlined names); every one now has an
exact-name home with its attribute/impl/field semantics:

- `codex_protocol_config_mcp_policy_surface.ml` (841 lines, 9
  pins): config_types ToolResultLogConfig (serde-default
  container, 2048), WebSearchFilters/UserLocation(+Type)/Config
  with From<WebSearchToolConfig>/From<WebSearchLocation>,
  ShellEnvironmentPolicyFilter, WindowsSandboxProxySettingsMode,
  TrustLevel, AltScreenMode (rename_all + strum Display +
  defaults); the whole mcp_policy tree (untagged identity order,
  tag="match" deny_unknown_fields matcher, manual
  McpServerRequirement Deserialize exact>command>url,
  PluginMcpRequirements::is_empty, BTreeMap ordering);
  mcp_approval_meta key constants + cancellation reason;
  ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID.  Matcher
  evaluation is config-crate upstream, not protocol.
- `codex_protocol_turn_permission_event_surface.ml` (1,312
  lines, 15 pins): ResolvedPermissionProfile /
  EscalationPermissions; raw filesystem seam
  (RawFileSystemSandboxEntry/Policy, missing-path behavior,
  FileSystemSandboxPolicyContext, TryFrom conversions incl.
  lossless raw_path_from_uri); SearchToolCallParams;
  BASE_INSTRUCTIONS_DEFAULT verbatim (20,751 chars);
  CodexCachedStr interning + ToolDescriptionPrefixes BTreeMap;
  CatalogModel/ModelOrigin; InvalidRequestCountry wording;
  turn_input annotated/injected (raw-vs-wrapped deserialize) /
  metadata update apply / TurnInputMode / submissions; 26
  instruction-tag constants; 17 named event payload structs
  with standalone serde shapes + EventMsg conversions;
  RetainedSourceId; RolloutEventPayload audio-rejection
  serialize/deserialize pair; prompts template constants under
  exact names.
- `codex_app_server_absent_wire_surface.ml` (1,434 lines, 10
  pins): v1 LoginApiKeyParams/UserSavedConfig/SandboxSettings/
  InterruptConversationResponse/Tools (+ ForcedLoginMethod,
  ForcedChatgptWorkspaceIds into_vec); v2
  AccountSessionsLogoutParams, FeedbackParams (includeLogs
  skip-false), AgentMessageDeltaExtension (empty public form),
  six Guardian*ReviewAction structs (camelCase source label
  unifiedExec, not core unified_exec), McpServerRefreshParams,
  ThreadTurnsListPage/ThreadItemsListPage (itemsRevision
  serde-default), DeferredItemOutput Display,
  ConfigWriteErrorCode, ThreadRealtimeItemContent camelCase
  wire + From<core> Frame->TranscriptSegment vs from_persisted,
  whole thread_list deferred-image surface (untagged
  input/item/rows, flatten entry/turn, skip rules),
  SchemaFixtureOptions, MESSAGE_BOARD_CLIENT_NAME /
  JSONRPC_VERSION.
- `codex_rollout_state_wrapper_surface.ml` (596 lines, 10
  pins): RolloutMaintenanceGuard lock (WouldBlock = None,
  explicit drop), compression trigger + metric-name constants +
  FailureMetric record shapes/tags, RolloutSearchCandidate/
  Matches, ConversationItem/ConversationsPage aliases,
  StateDbHandle, RolloutOrdinalState, RolloutRecorderParams,
  RolloutPersistenceTelemetry enabled rule, LogSinkQueueConfig,
  LogWriter/LogWriteFailureReporter/SqlitePoolWriteExt/
  SqliteWriteQueryExt/PathBufExt/ModelIdKind trait surfaces as
  module types, DirectionalThreadSpawnEdgeStatus, AclPolicy,
  ThreadGoalRow try_from_row, BackfillStats, Stage1JobClaim,
  six *_MIGRATOR statics, GoalStore/MemoryStore/
  SqliteQueueStore/SqliteReclamationWorker/
  SqliteQuickCheckManager/NfsDbMigration(+Outcome)/
  ThreadHistoryDb recover decision, ModelIdStoreFuture,
  DbTelemetryHandle, ModelFacingIdGeneratorState + RestoreError
  + id_at over the round-25 Feistel body.
- `codex_attribute_impl_field_census.ml` (298 lines, 3 pins):
  per-crate census table + the 180-entry absent registry with
  owning module per entry.

Production deviations found and fixed in production bodies:
- EnvironmentMcpPolicy was an opaque `{ emp_wire : J.t }` record
  in Codex_protocol_types; it is protocol-owned
  (mcp_policy.rs) and is now the typed matcher tree above.
- fs_entry_of_json inherited-metadata validation missed the
  protected-basename check and used invented wording; now
  deny + no-skip + .git/.agents/.codex/.aws basename with
  upstream "invalid or unsupported inherited metadata boundary".
- compression_trigger carried invented Shutdown/Manual
  variants; upstream RolloutCompressionTrigger is Startup|Rpc
  only.  Removed (no other occx caller).

ococ overlap registered only (ococ has no codex
config/mcp-policy/app-server/state wrapper surface; template
and generator bodies reused are occx's own earlier rounds);
nothing reused from ococ.

Remaining: absent-name surface 0 (180/180 homed); shallow pins
0.  Next layers not yet censused: private (non-pub) decls,
enum variant payloads/discriminants, field types per struct,
derive-trait sets per type, and cfg(target_os) conditional
surface.

## Round 28 (2026-12-25) — private decl / variant / field-type / derive / cfg layer census

Shallow pins and absent pub names were already 0, so this round
censused the layers round 27 named as next: private (non-pub)
decls, enum variant payloads/discriminants, field types per
struct, derive-trait sets, and cfg(target_os) surface, across
the owned crates at 52baeae (lexical, non-test .rs,
#[cfg(test)] modules stripped; pub totals reconcile with
round 27: 1272+13+16=1301 structs, 487+5+12=504 enums,
142+15+7=164 consts, 1+6=7 statics, 12+1=13 traits).

Census (`codex_private_variant_derive_cfg_census.ml`, 371
lines, 3 pins): 453 private decls at indent <= 4 (244 const,
83 struct, 73 type, 35 enum, 17 static, 1 trait) + 18 fn-local;
69 pub(crate)/pub(super) decls, absent 0.  Enum variants 1,967
(1,240 unit, 328 tuple, 399 struct), explicit discriminants 0,
#[repr] 0 in owned crates; 197 variant names have no exact
snake_case identifier in occx (upper bound — most bodied under
prefixed constructors or wire strings).  Field lines 8,508
(4,456 pub), 1,285 distinct type heads (Option 2,715, String
1,262, Vec 414, bool 384, i64 163, ThreadId 139).  Derive
attrs 1,826, trait names 12,499, 144 distinct sets (Clone
1,714, Debug 1,699, PartialEq 1,584, Deserialize 1,513,
Serialize 1,494, JsonSchema 1,437, TS 1,394, Eq 935, Copy 316,
Default 233, Hash 52, ExperimentalApi 44, Display 33).
#[cfg] attrs 270 (192 test, 38 target_os, 29 unix, 24 windows),
77 platform cfgs, 28 cfg! macros, 1 cfg_attr.

Of the private decls, 135 occurrences (133 unique names; the
two STARTUP_BACKFILL_* constants each have cfg(not(test))/
cfg(test) arms) occurred nowhere as an identifier in
occx/lib/protocol at round start (d7902028): 67 const, 35
struct, 18 enum, 10 static, 4 type, 1 trait.  Every one now
has an exact-name home:

- `codex_private_decl_protocol_history_surface.ml` (1,293
  lines, 15 pins): ROOT_SEGMENT + agent-name validation;
  CodexErrorInfoWire (serde(other) tag probe, strict known
  payloads); MultiAgentModeWire (none -> Custom(""));
  provider-auth default constants + non_zero_u64;
  LegacyDynamicToolSpec + normalize_dynamic_tool_specs
  (mixed canonical/legacy rejection, namespace grouping,
  defer_loading derivation); NOW_OVERRIDE cfg(test) seam;
  HookPromptXml parse/serialize; ToolSerde/ResourceSerde/
  ResourceTemplateSerde adapters + deserialize_lossy_opt_i64;
  RawMcpServerRequirement; FileSystemPermissionsDe /
  SerializedManagedFileSystemPermissions /
  TaggedPermissionProfile / PermissionProfileDe;
  TRUNCATED_MARKER; ModelInfoWithLegacyBaseInstructions(Ref)
  flatten + legacy promotion; METADATA_LINKS cfg!(linux|macos);
  Resolved/PreparedFileSystemEntry; StoredTargetedModeration;
  INTERNAL_CHAT_MESSAGE_METADATA_PASSTHROUGH_FIELD_BYTES +
  ResultMetadataEntry; McpMedia data_url; ResolvedPaths
  OnceLock; INVALID_PATH; history CODE_MODE_DELIVERY_INCOMPLETE
  + RolloutEventVisitor/RolloutEventMap rejected-audio capture.
- `codex_private_decl_rollout_state_surface.ml` (691 lines, 12
  pins): compression retry delay / line-reader inner / age +
  stale + runtime constants / CompressionPass /
  CompressionMeasurement + outcome tags / ColdFileState /
  histogram names + RATIO_BASIS_POINTS; UNAVAILABLE_DATA_URL;
  EVENT_MSG_MARKERS + RolloutFileVisitor module type;
  ROLLOUT_MAINTENANCE_LOCK; BackfillRolloutPath +
  FILENAME_TS_FORMAT; persistence metric names + sample
  denominator/label + TurnSizeTotals/CompletedTurnMeasurement/
  TurnMeasurementUpdate/CountingWriter; RolloutCmd /
  RolloutWriterTask / ThreadListArchiveFilter /
  ThreadListRepairMode / RolloutLineRef; OtelDbTelemetry;
  STARTUP_BACKFILL_* cfg pairs; MeasuredLines stop/metrics
  semantics; log queue/batch/flush constants, LogDbCommand,
  SpanLogContext/SpanFieldVisitor/MessageVisitor first-wins,
  PROCESS_LOG_UUID OnceLock; DEFAULT_BUSY_TIMEOUT, GOALS_DB /
  QUEUE_DB specs; FeedbackLogRow byte budget; reclamation
  intervals/reserve/pages + PassOutcome sleep table +
  ReclamationOptions; BACKUP_DIR_NAME + RECOVERY_BACKUPS
  task-local collect; rollback-journal timeouts; macOS ACL
  constants; IMAGE_DIRECTORY.
- `codex_private_decl_app_prompts_utils_surface.ml` (625
  lines, 10 pins): JsonSchemaEmitter + INTERFACE_MARKER;
  TypeScriptFixtureCollector first-error; four
  *ParamsTypeScript untagged TS enums; SandboxPolicyDeserialize
  with legacy restricted-access rejection wording; multi-agent
  hint texts verbatim; request-permission / full-access /
  review-exit template aliases; four review LazyLock<Template>
  statics as render functions; apps/plugins byte caps and
  intro/usage texts verbatim; ABSOLUTE_PATH_BASE/HOME
  thread-locals with restore; JsonByteCounter /
  AsciiJsonFormatter (\uXXXX + surrogate pairs) /
  BoundedBuffer WriteZero; MAX_DETAIL_BYTES.

Production deviation found and fixed: MultiAgentMode "none"
was accepted by the app-server thread/turn/settings params
codecs but emitted back as "none"; upstream deserializes via
MultiAgentModeWire (none -> Custom("")) and serializes
{"custom":""}.  `normalize_multi_agent_mode_field` in
codex_app_server_v2_thread_turn_codecs.ml now normalizes all
three params paths.  Other private-constant values audited
against production bodies (metric names, sample denominator,
compression ages, busy timeouts, unavailable data URL,
truncated marker, log queue capacity) already matched under
prefixed names.

ococ overlap registered only; nothing reused.

Remaining: absent private-name surface 0 (135/135 homed);
absent pub-name 0; shallow pins 0; explicit discriminants 0;
repr 0.  Next layers not yet censused: private fn bodies per
module, 197 absent variant names (upper bound, mostly
prefixed/wire-string bodied), per-struct field-type tables,
per-type derive sets, and cfg-arm body differences
(77 platform cfgs).

## Round 29 — private fn layer (2026-12-25)

Census layer: private fn bodies, the first next layer
registered in round 28.  Method: upstream codex 52baeae,
owned crates protocol / history / rollout / state /
app-server-protocol / prompts + utils/absolute-path,
utils/string, utils/output-truncation, utils/json-equality,
utils/path-uri, utils/model-facing-id, utils/redacted-string.
Non-test .rs only (not tests/, *_tests.rs, tests.rs;
#[cfg(test)] modules stripped lexically).  A private fn is a
fn declaration with no pub visibility: free fns, inherent
methods, trait-impl methods (no pub in Rust), fn-local impl
methods, and macOS extern "C" declarations.

Totals: 1,390 private fns (504 free / indent 0, 864 at impl
indent 4, 16 at indent 8, 6 at indent 12); 1,587 pub fns,
absent 0.  Absent at round start (de4f3ea3, exact name
nowhere as an identifier in occx/lib/protocol): 275
occurrences, 228 unique names — protocol 65, history 15,
rollout 68, state 58, app-server-protocol 44, prompts 9,
utils 16 (absolute-path 3, string 1, output-truncation 1,
json-equality 2, path-uri 5, model-facing-id 2,
redacted-string 2).  By kind: 138 free, 62 inherent methods,
62 trait methods, 2 fn-local (CompressionStats
scanned_file/measured_file), 11 macOS acl externs.  Absent
is an upper bound: most bodies already existed under prefixed
names or as wire strings.

Every absent occurrence now has an exact-name home (owner
submodules where a name repeats, e.g. from_str / deref /
as_ref / partial_cmp / make_vars / schema_id / record_*):

- `codex_private_fn_protocol_history_surface.ml` (1,337
  lines, 26 pins, 80 occurrences): AgentPath / ProfileV2Name
  FromStr+Deref, validate_absolute_path /
  validate_relative_reference, string_enum_schema_with_description,
  provider-auth cwd defaults, CollaborationMode settings_ref,
  UnexpectedResponseError display_body, decode_bytes +
  is_windows_1252_punct, deserialize_mcp_tool_input
  (TOML-representable), receiver_agent_identity,
  FileSystemPermissions::from_paths,
  ManagedFileSystemPermissions::from_sandbox_policy,
  materialize_project_roots_with, passthrough _mut,
  num-format formatter constructors, ReasoningEffort FromStr,
  optional model selector / RFC3339 deserializers,
  default_true / is_true, CatalogModel Deref/DerefMut,
  permission-profile intersection (bind_slash_tmp,
  is_metadata_name, normalize_policy, slash_tmp_root),
  writable/unreadable roots + resolve_file_system_path +
  local policy context, FromStr homes for the protocol enums,
  format_location, shell-environment make_vars cfg arms,
  is_referenceable, executed-tool-calls metadata bounding,
  local-alias matcher with_path; history envelope
  Deref/DerefMut, schema_id pair, session_cwd_from_items,
  envelope_ordinal, fits_record_budget, retained-context
  bounding + record_order, RolloutEventVisitor/Map seeds.
- `codex_private_fn_rollout_surface.ml` (1,308 lines, 16
  pins, 68): compression stats/job drain/is_cold (7d)/
  same_file_state/saturating_i64, image mark_slots +
  replace_in_user_event, directory/flat traversal arms,
  list_files scan + cancellation, persistence metrics
  (add_to_totals / finish_turn / response_item_type /
  record_item_bytes / enabled_metrics), recorder writer task
  + state machine (add_items / write_pending_with_recovery /
  enter_recovery_mode / ensure_writer_open / write_session_meta
  / rollout_writer loop), thread listing + search-term filter,
  rg path bytes cfg arms, rollout_contains + conversation
  text extraction + char boundaries, cancellable reader,
  session-index reverse scan, state-db init roots/lease arms,
  seven macOS ACL externs (off-macOS None/-1).
- `codex_private_fn_state_surface.ml` (1,002 lines, 12 pins,
  58): extract apply_session_meta_from_item / apply_turn_context
  / apply_response_item, LogDbLayer on_new_span / on_record /
  on_event, SpanFieldVisitor + MessageVisitor record_* (first
  thread_id / message wins), format_fields / append_fields /
  format_feedback_log_body, current_process_log_uuid,
  run_inserter batch/flush, copy_buffered (1 MiB), pool close,
  history recovery lock (5s/25ms) + open-under-lock,
  open_pool_inner ordering, thread_goal_from_row,
  prune_by_age_and_size, memories stage1/phase2/enqueue SQL
  arms + datetime_from_epoch_seconds, project_from_row_in_tx /
  replace_roots / push_project_order, outcome_after_error
  (SQLITE_BUSY/LOCKED/INTERRUPT), corruption source + backup
  paths, attachment_from_row, renumber_section_positions,
  spawn-edge list/insert arms, four private ACL externs.
- `codex_private_fn_app_prompts_utils_surface.ml` (1,079
  lines, 12 pins, 69): export filtering over real directories
  (filter_experimental_ts / filter_request_ts / type-field
  filters / definition filters / remove_generated_type_files /
  json+ts recursive walks / read_json_value / ScanState
  in_ignored_syntax / Depth is_top_level / non-v2 ref collect /
  v1 variant stripping / ensure_dir / index generation),
  schema-fixture collector arms, thread-history ItemTimes /
  from_pending_turn / accumulator push arms / PendingTurn
  with_status/with_started_at, non_empty_category,
  ConfigLayerSource partial_cmp by precedence,
  serialize_file_data, default_hook_source,
  dynamic_tool_error_success_schema, MCP elicitation integer
  schema coercion, deserialize_patch_name, other-error-info
  serde pair, string-enum schema; prompts content_kind /
  type_markers for guardian policy+classifier, multi-agent
  role, permissions + render_review_prompt; utils
  is_windows_drive_absolute_path, AbsolutePathBuf AsRef/Deref,
  parse_markdown_hash_location_point, truncate_output_iter,
  json-equality take_key/take_value cursor,
  render_opaque_fallback / is_windows_separator /
  incompatible_convention / PathUri FromStr /
  validate_common_known_uri, ModelEnvironmentId FromStr /
  decimal_width, RedactedString Deref/DerefMut.
- `codex_private_fn_census.ml` (416 lines, 3 pins): per-crate
  census table, layer totals, 275-entry absent registry with
  crate/file/indent/name/home module.

Modelled deltas (documented per file): async bodies as
synchronous bodies, &mut returns as refs/records, Deref/AsRef
as identity projections, JoinSet/mpsc as lists, SQL through
plan-executor callbacks, macOS ACL externs as off-macOS
None/-1, export tree bodies applied to real directories.

Production deviation found and fixed in
`codex_state_log_reclamation_runtime.ml` (sink_should_write,
upstream state/src/log_db.rs on_event): (1) bare sqlx /
sqlx_core / sqlx_sqlite targets were retained — upstream drops
by first target segment, bare included; (2) every codex_otel*
target was dropped by a prefix arm upstream does not have
(only codex_otel.log_only / trace_safe are off, via the
default filter table); (3) the h2 ping-pong guard matched any
h2 target at WARN only — upstream is exact target
h2::proto::ping_pong at any level.  Pins added for bare sqlx,
ERROR ping-pong, retained codex_otel.other INFO, dropped
tokio::task TRACE.  Second deviation, found by the new
AgentPath pins: round 28's validate_agent_name in
`codex_private_decl_protocol_history_surface.ml` lacked the
charset arm — upstream rejects anything outside
[a-z0-9_] with "agent_name must use only lowercase letters,
digits, and underscores"; uppercase names were accepted.
Fixed in place.

ococ overlap registered only; nothing reused.

Remaining: absent private-fn surface 0 (275/275 homed);
absent pub-name 0; shallow pins 0; absent private decl 0.
Next layers not yet censused: 197 absent variant names
(upper bound, mostly prefixed/wire-string bodied),
per-struct field-type tables, per-type derive sets, and
cfg-arm body differences (77 platform cfgs).  Private use
imports (3,079 private of 3,712 uses) and the field-name
layer were sized this round but not taken: imports are
mostly dependency-registry noise, and the rough field census
(245 absent occurrences / 193 unique) still contains
fn-parameter and derive-path false positives.

Selftest round 29: `TMPDIR=~/workspace/.tmp-cache dune build
-j2 occx/lib/protocol/codex_protocol_selfcheck.exe` clean;
full protocol selfcheck run (not a subset): 1,846 ok, 0 FAIL,
"all self-checks passed".  First full run had 6 FAIL, all in
the new pins (2 pin errors: SandboxPolicy tag spelling,
char_start_before nth semantics; 2 missing-dir pins polluted
by a /nonexistent-xyz directory earlier pins create; 1 pin
using a non-experimental type name; 1 real deviation, the
validate_agent_name charset arm above) — fixed and rerun
green in full.

## Round 30 — variant name / variant wire-name layer (2026-12-25)

Census layer: enum variant names and their serde wire names,
the first next layer registered in rounds 28-29.  Method:
upstream codex 52baeae, owned crates protocol / history /
rollout / state / app-server-protocol / prompts + the named
utils subcrates; non-test .rs (not tests/, *_tests.rs,
tests.rs; #[cfg(test)] stripped).  Totals: 529 enums, 2,069
variants (1,311 unit, 336 tuple, 422 struct; protocol 1,103,
app-server-protocol 731, state 90, rollout 61, history 52,
utils/path-uri 26, prompts 4, utils/model-facing-id 2).
Absent at round start (b518119a; serde snake_case spelling --
underscore before every non-initial uppercase, so OAuth ->
o_auth -- nowhere as an identifier in occx/lib/protocol):
258 occurrences, 226 unique spellings, 122 enums (protocol
96, app-server-protocol 119, state 17, rollout 6, history 2,
utils/path-uri 16, utils/model-facing-id 2).  Absent is an
upper bound: most bodies already existed under prefixed
constructors (Plan_prolite, Mcp_auth_oauth) or Capitalized
constructors (Prefer_structured, Keep_all, No_card).  Every
absent occurrence now has an exact-name home:

- `codex_variant_name_surface.ml` (1,363 lines, 10 pins):
  serde rename_all engine transcribed 1:1 (snake/kebab insert
  before every non-initial uppercase; camelCase lowercases
  only the first character, OAuth -> oAuth, VSCode -> vSCode;
  lowercase/UPPERCASE/PascalCase/SCREAMING forms), one
  submodule per owning enum (122) with each absent variant
  bound under its exact snake spelling to a descriptor
  (upstream variant, wire name, rename rule or explicit
  rename, payload kind, ordinal, serde/untagged flags); pins
  check all 258 descriptors against the rename engine.
  Production bodies for the wire gaps below:
  AwsCredentialType and TurnSettingsUpdateStatus camelCase
  codecs (+ core-outcome projection, Rejected has no v2
  status), InitialHistory externally-tagged JSON (unit
  variants bare strings, Resumed/Forked single-key objects,
  history_revision serde(skip), rollout_path null), and
  RetainedContextOrder externally-tagged u64 shapes.
- `codex_variant_wire_census.ml` (1,133 lines, 3 pins):
  per-crate census, layer totals, 258-entry absent registry
  with home module, registry/descriptor agreement.

Wire audit: of 1,455 serde-derived non-untagged variants, 34
wire names occurred nowhere as a quoted string in occx.
Triage: ThreadSource (10) and ContentItemNamespace (5) are
serde from/into String -- plain-string bodies already exact;
CodexErrorDetails::APISpendLimitExceeded is a strum
discriminant (serde form a_p_i_spend_limit_exceeded, strum
analytics form api_spend_limit_exceeded already bodied).
The remaining 18 were real gaps/deviations, fixed in
production bodies:

- McpAuthStatus::OAuth core wire was "oauth"; serde
  snake_case gives "o_auth" (v2 camelCase "oAuth" was already
  right).  Fixed in codex_event_payloads, with
  mcp_auth_status_of_string and serde unknown-variant wording.
- SandboxType had only metric tags; camelCase wire codec
  added.  SandboxOverride had no type at all (is_no_override
  compared against the invented string "no_override"); typed
  with default, is_no_override and camelCase codec.  Both in
  codex_items.
- AsyncClassifierMode was an opaque J.t field in
  GuardianV2ModelConfig; now typed (snapshot/conversation,
  default conversation) in codex_openai_models.
- RolloutImageMode wire codec (inline/blob_references,
  default inline) in codex_rollout_recorder.
- AwsCredentialType accessKeys, TurnSettingsUpdateStatus
  targetUnavailable, InitialHistory and RetainedContextOrder
  shapes as above.

ococ overlap registered only; nothing reused.

Remaining: absent variant-name surface 0 (258/258 homed);
absent pub-name 0; absent private decl/fn 0; shallow pins 0.
Next layers not yet censused: per-struct field-type tables,
per-type derive sets, cfg-arm body differences (77 platform
cfgs), and the field-name layer sized in round 29 (245
absent occurrences / 193 unique, still containing
fn-parameter false positives).

Selftest round 30: `TMPDIR=~/workspace/.tmp-cache dune build
-j 2 --build-dir ~/workspace/.tmp-cache/build-protocol30
occx/lib/protocol/codex_protocol_selfcheck.exe` clean (separate
build dir: the shared _build was locked by another track;
default /tmp tmpfs was full, so the run used
TMPDIR=~/workspace/.tmp-cache/run-protocol30).  Full protocol
selfcheck run (not a subset): 1,861 ok, 0 FAIL, "all
self-checks passed" (+15 over round 29's 1,846).

## Round 31 — field-name layer (2026-12-25)

Census layer: field names, the layer sized roughly in round 29
(245 absent occurrences / 193 unique, with fn-parameter false
positives) and registered again in round 30.  Method: upstream
codex 52baeae, owned crates protocol / history / rollout / state
/ app-server-protocol / prompts + the named utils subcrates;
non-test .rs (not tests/, *_tests.rs, tests.rs; #[cfg(test)]
items stripped).  A field is a named struct field or enum
struct-variant field only — fn parameters, patterns, tuple
fields and macro templates are excluded, which is the
false-positive removal round 29 asked for.  Totals: 5,978
fields (5,046 struct, 932 variant; 4,453 pub, reconciling with
round 28's 4,456 pub field lines), 1,996 unique names, 1,669
field-bearing owners (1,334 brace structs + 526 brace enums;
the 3 macro-generated enums ClientRequest / ClientResponse /
ClientResponsePayload carry no named fields of their own, their
params structs are counted).  Explicit serde renames 161,
flatten 47, skip 25; rename rules camelCase 2,765, snake_case
125, kebab-case 3, lowercase 2, none 3,083.  Absent at round
start (5d73a4f3; exact name nowhere as an identifier in
occx/lib/protocol code, strings and comments do not count):
928 occurrences, 696 unique names, 415 owners
(app-server-protocol 696, protocol 124, history 50, rollout
33, state 22, prompts 3).  The count is larger than round 29's
rough 245 because that sizing counted quoted wire strings and
comment mentions as presence; absent is still an upper bound,
most bodies exist under prefixed record fields or as JSON
keys.  Every absent occurrence now has an exact-name home (one
submodule per owning type/variant; OCaml keywords inherit /
method take a trailing underscore):

- `codex_field_name_surface.ml` (1,122 lines, 6 pins, 232
  core-crate fields): serde_derive RenameRule::apply_to_field
  transcribed 1:1 (camelCase via PascalCase with first letter
  lowered, so v2_ready -> v2Ready; kebab/lowercase/Pascal/
  screaming arms), one submodule per owner with each absent
  field bound under its exact name to a descriptor (owner,
  variant, wire name, rename rule or explicit rename, upstream
  type text, visibility, ordinal, skip/flatten/default); pins
  check all descriptors against the rename engine plus the
  production codecs below.
- `codex_field_name_app_server_config_surface.ml` (1,103
  lines, 1 pin, 321): v2 config/plugin/apps/browser-use/
  computer-use config field homes.
- `codex_field_name_app_server_wire_surface.ml` (1,551 lines,
  1 pin, 375): remaining app-server params/response field
  homes.
- `codex_field_name_census.ml` (1,038 lines, 3 pins):
  per-crate census, layer totals, 928-entry absent registry
  with crate/file/owner/variant/name/wire/home, registry /
  descriptor agreement.

Wire audit: of 4,737 serde-derived non-skip non-flatten
fields, 58 wire names occurred nowhere as a quoted string in
occx (protocol 8, app-server-protocol 50).  Triage:
HookPromptXml @hook_run_id / $text are quick-xml attribute/text
names whose XML body already matched exactly
(serialize/parse_hook_prompt_fragment).  The app-server 50 are
newer params/response types (account sessions, bedrock
discovery, diagnostics, memory status, thread queue/guardian
review/sample/timeline, remote-control clients, fs unique
directory, project move, v1 getAuthStatus includeToken, ...)
carried by the generic envelope — params stay opaque JSON, so
wire is preserved — and by the generated schema; they now also
have typed field descriptors above.  The remaining protocol
gaps were real missing production codecs, fixed:

- WebSearchToolConfig / WebSearchLocation had merge bodies but
  no serde codec; `web_search_tool_config_to_json/of_json` and
  the location pair in codex_config_types.ml now emit explicit
  nulls (no skip_serializing_if upstream), decode missing keys
  as None, and reject an unknown context_size.
- Chunk (orig_index / deleted_lines / inserted_lines) had no
  type at all; typed with JSON codec in
  codex_protocol_types.ml.
- RequestPermissionsResponse had a record but no codec;
  `request_permissions_response_to_json/of_json` in
  codex_event_payloads.ml now implement scope default turn,
  strict_auto_review default false and skipped when false,
  permissions required.
- TokenUsage.codex_rollout_budget_units is
  #[serde(default, skip_serializing)]: decode dropped it and
  the record has no slot (adding one would break record
  literals in other lines, out of scope this round);
  `token_usage_codex_rollout_budget_units_of_json` preserves
  the decoded JSON number exactly, and serialization still
  omits it.  Registered as the one modelled delta of the
  round.

ococ overlap registered only; nothing reused (ococ has no
codex field wire surface).

Remaining: absent field-name surface 0 (928/928 homed);
absent pub/private/variant name 0; shallow pins 0.  Next
layers not yet censused: per-struct field-type tables (this
round's descriptors carry type text for the absent cluster
only), per-type derive sets, and cfg-arm body differences
(77 platform cfgs).

Selftest round 31: `TMPDIR=~/workspace/.tmp-cache/protocol31/run
dune build -j1 --build-dir ~/workspace/.tmp-cache/protocol31/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 1,876 ok, 0 FAIL, "all
self-checks passed" (+15 over round 30's 1,861; the waiting-type
cases made the run slow, no compress flake this run).

## Round 32 — field-type layer (2026-12-25)

Census layer: per-struct field-type tables, the first next layer
registered in round 31 (derive sets and cfg-arm body differences,
77 platform cfgs, remain registered).  Method: upstream codex
52baeae, owned crates protocol / history / rollout / state /
app-server-protocol / prompts + the named utils subcrates;
non-test .rs (not tests/, *_tests.rs, tests.rs; #[cfg(test)]
items stripped).  A field is a named struct field or enum
struct-variant field, as in round 31.  Brace-accurate recount:
6,116 fields (5,184 struct, 932 variant; 4,550 pub), 1,266
unique type texts, 452 distinct head constructors, 947 unique
named type components.  The recount is +138 over round 31's
5,978 (app-server-protocol +136, state +2; every other crate,
the 932 variant count and the pub reconciliation agree), so
round 31 missed 138 struct fields; 6,116 is the denominator
here and the delta is registered in the census, not hidden.
Shape table: Option-headed 2,569 (option depth 1: 2,541,
depth 2: 38), String 1,310, Vec-headed 402 (contains Vec 554),
bool 349, i64 123, ref 72, contains map 98, set 12, Arc 45,
Box 28, dyn 3, path-qualified 176, generic depth 0/1/2/3 =
2,937/2,863/301/15.  A named component (capitalized identifier
in the type text, path segments included) is absent when
neither its exact name nor its snake_case form occurs as an
identifier in occx/lib/protocol code at round start (15033a94),
excluding primitives and the modelled wrapper vocabulary
(Option/Vec/Box/Arc/HashMap/String/PathBuf/JsonValue/...).
Absent: 60 components, 104 occurrences, 103 affected fields
(protocol 31, app-server-protocol 25, state 19, rollout 18,
history 9, utils/path-uri 1; one field, RolloutWriterState.
image_db, carries two: OnceCell + RolloutImageDb).
Classification: 38 owned types, 5 import aliases
(ReasoningEffortConfig, ReasoningSummaryConfig, McpTool,
McpResourceTemplate, McpResourceContent), 14 external-crate
types (sqlx SqlitePool/SqliteConnection, time OffsetDateTime,
OnceCell, http StatusCode, AtomicI64, HttpError, IgnoredAny,
MetricsClient, BufReader, OwnedHandle, Regex,
NetworkDecisionSource, ThreadContextIds), 3 traits
(CyberFallbackProgressSink, LogWriteFailureReporter,
SessionModelIdStore).  Absent is an upper bound: most bodies
already existed under another name or as opaque JSON in the
generic app-server envelope.  Every absent component now has
an exact-name home:

- `codex_field_type_surface.ml` (985 lines, 14 pins): type-shape
  engine over upstream type text (head constructor with path
  segments, option/generic depth, ref/dyn/vec/map flags,
  component extraction), one submodule per absent component
  (60) with its descriptor (kind, origin, occurrences), and
  typed production bodies: reasoning_effort_config /
  reasoning_summary_config alias types with default medium,
  sanitized_git_url over the existing sanitize body (optional
  form degrades malformed legacy origins to None),
  serde_redacted_string (transparent decode, "[redacted]"
  encode), registered_environment_id, network_decision_source
  snake_case codec, jsonrpc_error_error codec (data skipped
  when none), rollout_event_metadata default, window_id_wire
  untagged codec (id or legacy number), environment_status_kind
  / environment_shell_info, bedrock_aws_profile /
  bedrock_environment_credential (explicit "type" rename,
  region null emitted, no skip upstream), the three
  user_verification_*_reason codecs, and modelled external
  forms (status_code ranges, offset_date_time, once_cell with
  set-fails-if-initialized, atomic_i64 fetch-add, ignored_any,
  sqlite pool/connection handles).
- `codex_field_type_census.ml` (362 lines, 5 pins): per-crate
  census, layer totals with the round-31 recount delta, shape
  and head tables, 60-entry absent registry, 103-entry
  affected-field registry with crate/file/owner/variant/name/
  type/absent components, registry/descriptor/shape agreement.

Production deviation found and fixed while writing the new
codecs: the first bedrock profile/credential codec draft
dropped a None region (the J.obj skip convention); upstream
has no skip_serializing_if on region, so None must emit an
explicit null.  Fixed in place before the selftest run.  No
other production deviation: the wire-facing absent types
(SanitizedGitUrl, SerdeRedactedString, WindowIdWire legacy
number, NetworkDecisionSource decider arm) already had exact
bodies under other names, now typed and pinned.

ococ overlap registered only; nothing reused.

Remaining: absent field-type component surface 0 (60/60 homed,
103/103 affected fields registered); absent pub/private/
variant/field name 0; shallow pins 0.  Next layers not yet
censused: per-type derive sets and cfg-arm body differences
(77 platform cfgs).

Selftest round 32: `TMPDIR=~/workspace/.tmp-cache/protocol32/run
dune build -j 2 --build-dir ~/workspace/.tmp-cache/protocol32/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 1,897 ok, 0 FAIL,
"all self-checks passed" (+21 over round 31's 1,876).  The
first run died on a full /tmp tmpfs (stale round-29 tools
build dir, removed; it is ephemeral cache) with
Sys_error("No space left on device") before printing; the
rerun above is the full green run.

## Round 33 — derive-set + cfg-arm layers (2026-12-25)

Census layers: per-type derive sets and cfg-arm body
differences, the two layers registered since round 28 (77
platform cfgs).  Method as before: upstream codex 52baeae,
owned crates protocol / history / rollout / state /
app-server-protocol / prompts + the named utils subcrates;
non-test .rs, #[cfg(test)] items stripped.

Derive layer: 1,934 type declarations (1,395 struct, 539
enum), 1,840 with a derive set, 94 without, 144 distinct
sets, 12,679 per-type trait memberships over 22 traits
(Clone 1,734, Debug 1,719, PartialEq 1,604, Deserialize
1,533, Serialize 1,514, JsonSchema 1,457, TS 1,414, Eq 955,
Copy 336, Default 233, Hash 52, ExperimentalApi 44, Display
33, Error/Ord/PartialOrd 12, IntoStaticStr/EnumIter 5,
FromRow 2, EnumDiscriminants/AsRefStr/EnumString 1).
Reconciliation with the lexical counts of round 28: 1,826
derive attrs = 1,824 directly-attributed types + the second
derive(Default) attr on app-server SessionSource + the
v2_enum_from_core macro template (1 attr, 9 traits, 21
instantiations recorded expanded); 12,499 lexical trait
occurrences vs 12,679 memberships is the macro expansion
(+180).  The one cfg_attr is PrecomputedExports'
cfg_attr(test, derive(Debug, PartialEq, Eq, serde::Serialize)).
Absent at round start: no per-type derive-set home for any
deriving type and no exact-name bodies for the rare traits.
Every type's set is now registered
(`codex_derive_set_registry_core.ml` 924 lines / 903 types,
`codex_derive_set_registry_app_server.ml` 1,048 / 1,031),
with census + agreement pins in `codex_derive_set_census.ml`
(303 lines, 7 pins; the only derive-law violator is
ProfileWorkspaceRoot, Eq with a manual PartialEq impl) and
the obligation engine + rare bodies in
`codex_derive_set_surface.ml` (926 lines, 18 pins): trait
obligation classification, derive-set consistency laws,
strum/heck rename engine, Display tables for all 33 types
(EventMsg 88 variants, ServerNotification 90 method names,
ClientNotification 1), IntoStaticStr tables (5 types +
CodexErrKind 54 discriminants with the api_spend_limit /
landlock overrides), EnumString inverse, EnumIter lists (5),
Ord comparators (declaration order incl. FileSystemAccessMode
Read<Write<Deny and RealtimeVoice 35, RequestId
String<Integer, RetainedContextOrder Inherited<Local,
field-order struct comparators, AbsolutePathBuf
component-wise), Hash consistency model, thiserror message
bodies/templates for the 12 Error types, sqlx FromRow column
tables + decoder (LogRow 10, FeedbackLogRow 4).

Production deviations found and fixed in place: three
Display derives have no strum serialize_all, so they render
verbatim variant names, not the serde wire form occx had as
its only string body -- `auth_mode_display` in
codex_protocol_auxiliary_types.ml (ApiKey/Chatgpt vs wire
apikey/chatgpt; later variants keep their explicit strum
spellings), `exec_command_source_display` in
codex_event_payloads.ml (UserShell vs user_shell),
`review_decision_display` in codex_approvals.ml (Approved /
Denied / TimedOut vs approved / denied / timed_out).  Also
registered: EventMsg Display turn_started/turn_complete
against wire task_started/task_complete, and payload-dropping
Display for MultiAgentMode::Custom / AskForApproval::Granular.

cfg layer: 82 non-test #[cfg] attrs = 77 platform (unix 26,
target_os="macos" 23, windows 13, target_os="linux" 5,
not(windows) 3, not(target_os="windows") 2,
target_os="windows" 2, not(unix) 2, and one
all(test, not(target_os="windows")) gating a test module, so
76 production platform arms) + 5 not(test); 28 cfg! macros;
1 cfg_attr.  Platform attrs by crate: protocol 28, state 22,
rollout 19, utils/path-uri 6, utils/absolute-path 2.  Every
arm is registered with crate/file/line/condition in
`codex_cfg_arm_census.ml` (252 lines, 6 pins) and classified
to its semantic home; `codex_cfg_arm_surface.ml` (628 lines,
14 pins) is the platform-decision home: cfg-condition
evaluator, shell-environment arms over the production
for_platform bodies (core allowlists, case-insensitive
windows removal/override, PATHEXT workaround), path
convention/platform identity, opaque-path bytes (unix raw vs
windows UTF-16LE, odd-length decode rejection), absolutize
path_with_base windows has_root/drive-relative arms, home
expansion ~\ windows-only, permissions decisions
(METADATA_LINKS linux|macos, SlashTmp/optional_read unix,
include_resolved_gitdirs by projection, linux ELOOP filter,
seatbelt macos-only, allows_reopening/seccomp linux-only,
macOS metadata case-alias + pathconf decision), intersection
tmp decisions, rollout arms (0o600 temp mode, ctime
same_file_state, access-metadata copy order + macOS
delete-deny ACL rejection, directories_to_sync,
path_from_rg_bytes pair), state arms (private-db unix mode /
nlink checks, macOS check_acl DenyOnly/NoEntries decision,
windows guard, NFS unix lock / permission confirmation /
owner-rw / same_file dev-ino vs non-unix false), and the
not(test)/cfg_attr constant arms.  OS-call arms (macOS ACL
FFI, windows private handles, seatbelt resolution) are
modelled as the decision over their inputs, not executed.

ococ overlap registered only; nothing reused.

Remaining: absent derive-set surface 0 (1,840/1,840 deriving
types registered, rare-trait bodies homed); absent cfg-arm
surface 0 (77/77 platform attrs + 28/28 cfg! + 5/5 not(test)
+ 1/1 cfg_attr registered and classified); absent
pub/private/variant/field-name/field-type 0; shallow pins 0.
No registered next layer remains in the protocol census
stack; further depth would be a new layer definition (e.g.
per-field serde attribute tables, manual impl bodies).

Selftest round 33: `TMPDIR=~/workspace/.tmp-cache/protocol33/run
dune build -j 2 --build-dir ~/workspace/.tmp-cache/protocol33/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 1,946 ok, 0 FAIL, "all
self-checks passed" (+49 over round 32's 1,897).  The first
run had 1 FAIL (RealtimeVoice order table length pinned as 40,
actual 35 variants; table was right, pin was wrong), fixed
and rerun green; the toolchain disappeared once mid-round
(service restart) and was restored with
~/workspace/occx-toolchain/restore-toolchain.sh.

## Round 34 — serde attribute layer (2026-12-25)

New census layer (the per-field serde attribute tables named
at the end of round 33; shallow pins and absent
pub/private/variant/field-name/field-type/derive-set/cfg-arm
surfaces were already 0).  Method as before: upstream codex
52baeae, owned crates protocol / history / rollout / state /
app-server-protocol / prompts + the named utils subcrates;
non-test .rs, #[cfg(test)] items stripped with line numbers
preserved.

Census: 2,869 attribute occurrences = 2,846 #[serde(...)] +
11 #[serde_with::skip_serializing_none] + 11 #[serde_as(...)]
+ 1 #[serde_with::serde_as]; 3,958 serde key occurrences over
24 keys (rename_all 1,214, default 1,127,
skip_serializing_if 862, rename 286, tag 96,
deserialize_with 53, flatten 48, alias 46,
deny_unknown_fields 43, untagged 36, skip 29,
serialize_with 28, with 19, other 17, transparent 10,
rename_all_fields 9, skip_deserializing 7, try_from 6, into
6, from 5, content 4, skip_serializing 3, borrow 3, remote
1); 293 distinct normalized inner forms; 5 macro templates
(rename = $wire in app-server common.rs).  By crate:
app-server-protocol 1,591, protocol 1,165, history 90,
rollout 10, state 5, utils/path-uri 3,
utils/model-facing-id 2, utils/redacted-string 2,
utils/json-equality 1; prompts and the other named utils
subcrates have none.  Every occurrence is registered with
crate/file/line/family/inner text
(`codex_serde_attr_registry_core.ml` 1,299 lines / 1,278
entries, `codex_serde_attr_registry_app_server.ml` 1,612 /
1,591), counts and registry agreement in
`codex_serde_attr_census.ml` (197 lines, 8 pins), semantics in
`codex_serde_attr_surface.ml` (758 lines, 19 pins): attribute
parser, serde rename-rule engine (field and variant forms;
occurring rules camelCase/snake_case/lowercase/kebab-case/
SCREAMING_SNAKE_CASE), representation decision (transparent
10, untagged 36, adjacently tagged 4, internally tagged 92,
externally tagged the rest; tag values type/kind/method/
mode/match/state/handlerType/role), per-field wire decision
(serialize name, deserialize names incl. aliases, skip /
skip_serializing / skip_deserializing directions, default
kind, flatten), duplicate-field and unknown-field decisions,
other-variant catch-all decode, the skip_serializing_if
predicate table (12 predicates, 862 occurrences, incl. the
inverted is_true and should_serialize_reasoning_content),
the default-fn value table (10 fns), and with /
serialize_with / deserialize_with module semantics
(double_option tri-state, unwrap_or_skip, OptionalWireItemId,
DefaultOnError, empty-path-as-none, named codecs classified).

Production deviations found by auditing the rare keys
(alias/other/deny_unknown_fields/flatten/transparent/skip
directions/default fns) against production codecs and fixed
in place: (1) RequestPermissionsEvent dropped its
environment_id alias on decode (known for extra-field
purposes, never read) -- now accepted; (2)
ExecApprovalRequestEvent silently preferred environmentId
when both it and alias environment_id appeared -- now the
serde duplicate-field error; (3) RequestPermissionsArgs had
no codec at all -- added beside the type (rename
environment_id, alias environmentId with duplicate-field
error, reason skip-if-none, required permissions).
Registered but not changed: the 3 serde(skip) EventMsg
variants and app-server InheritedMetadata keep occx's
in-process wire form (upstream serde refuses to serialize a
skipped variant; occx's event_msg_to_json has no error
channel, so that is a correctness-pass API decision).

ococ overlap registered only; nothing reused.

Remaining: absent serde-attribute surface 0 (2,869/2,869
occurrences registered, 3,958/3,958 key occurrences
classified, semantics homed); absent
pub/private/variant/field-name/field-type/derive-set/cfg-arm
0; shallow pins 0.  Next layers not yet censused: manual
impl bodies, ts/schemars/strum attribute tables (2,296 /
141 / 51 lexical occurrences at round start).

Selftest round 34: `TMPDIR=~/workspace/.tmp-cache/protocol34/run
dune build -j 2 --build-dir ~/workspace/.tmp-cache/protocol34/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 1,975 ok, 0 FAIL,
"all self-checks passed" (+29 over round 33's 1,946).  The
first run had 2 FAIL (distinct-key count pinned as 23,
actual 24; registry and key census were right), fixed and
rerun green.

## Round 35 — generator attribute layer (2026-12-25)

New census layer (the ts/schemars/strum attribute tables named
at the end of round 34; shallow pins and absent
pub/private/variant/field-name/field-type/derive-set/cfg-arm/
serde-attribute surfaces were already 0).  Method as before:
upstream codex 52baeae, owned crates protocol / history /
rollout / state / app-server-protocol / prompts + the named
utils subcrates; non-test .rs, #[cfg(test)] items stripped
with line numbers preserved, comments and string literals
masked so doc mentions are not counted.

Census: 2,493 attribute occurrences = 2,295 #[ts(...)] + 140
#[schemars(...)] + 51 #[strum(...)] + 7
#[strum_discriminants(...)]; 2,772 key occurrences (ts 2,560
over 14 keys: export_to 944, optional 806, rename_all 222,
type 200, rename 183, as 71, tag 61, skip 34, untagged 13,
optional_fields 10, concrete 6, rename_all_fields 5, inline
4, flatten 1; schemars 154 over 10 keys: with 49, skip 35,
rename 23, rename_all 15, skip_serializing_if 9, schema_with
7, deny_unknown_fields 7, required 6, title 2, range 1;
strum 51 over serialize_all 34 / serialize 17;
strum_discriminants 7 over strum/serde 2 each, name/derive/
doc 1 each); 281 distinct normalized inner forms; 4 macro
templates ($wire in app-server common.rs).  By crate:
app-server-protocol 1,872, protocol 610, utils/path-uri 7,
history 3, state 1; prompts, rollout and the other named
utils subcrates have none.  Reconciliation with the round-34
lexical counts: ts 2,296 = 2,295 real + 1 doc-comment mention
(common.rs), schemars 141 = 140 + 1 string literal
(export.rs), strum 51 real with the 7 strum_discriminants
counted as their own family.  Validating the extractor
against the round-34 serde registry also showed that
registry's 2,869 includes 7 doc-comment mentions of
#[serde(default)] (real attributes 2,862); registered here,
not changed this round.  Every occurrence is registered with
crate/file/line/family/inner text
(`codex_generator_attr_registry_core.ml` 642 lines / 621
entries, `codex_generator_attr_registry_app_server.ml` 1,893
/ 1,872), counts and registry agreement in
`codex_generator_attr_census.ml` (212 lines, 9 pins),
semantics in `codex_generator_attr_surface.ml` (766 lines,
16 pins): attribute parser (nested concrete(...)/range(...)
forms, raw-string values, $wire templates), ts field decision
and rendering (optional drops one null layer and adds '?',
optional = nullable keeps every null layer, optional_fields
acts as optional, double Option renders "T | null | null" as
in ThreadStartParams.serviceTier, type override verbatim,
skip/flatten omit the field line), ts type decision
(export_to layout v2/ 940 + protocol/ 4, tag values
type/kind/mode/handlerType/state, untagged, concrete
substitutions, rename_all/rename_all_fields), schemars field
decision (with type, schema_with classification and fragments
-- nullable_string_schema anyOf string/null,
dynamic_tool_error_success_schema boolean const false --,
required forcing the required list despite Option as in
Account.email, range bounds with MAX_MCP_HOOK_CONTEXT_TOKENS
resolved to 10000, skip/rename/skip_serializing_if),
schemars type decision (rename/rename_all/deny_unknown_fields/
title), strum variant-name decision (explicit serialize wins,
then serialize_all rule, then verbatim -- AuthMode.ApiKey
displays "ApiKey"), and the strum_discriminants forwarding
decision (CodexErrKind name/derives/doc plus forwarded
strum/serde attribute text).

Production deviations found by auditing the rare keys
(flatten/concrete/range/schema_with/required) against the
round-15 generator module and fixed in place
(`codex_pydantic_smart_union_generator.ml`): (1) the attribute
parser split concrete(Rows = Rows) and range(min = 1, ...)
at the nested '=', mangling the key and losing every concrete
substitution -- nested forms now parse as nested; (2)
ts(flatten) (SiteReceipt.publication) was ignored by
field_fate -- now ff_ts_flatten, distinct from serde(flatten);
(3) schemars(required) and schemars(schema_with = ...) were
ignored -- field_fate now records ff_schema_required /
ff_schema_with_fn / ff_schema_range, and
schema_field_with_attrs emits the schema_with fragments,
including the boolean const false the plain bool fragment
dropped.  Registered but not changed: the one
schemars(range(...)) (MCP hook additional_context_limit,
Option<usize>) has no minimum/maximum effect in the upstream
golden schema (minimum stays 0.0 from usize, no maximum), so
its bounds are recorded in the decision, not merged into the
fragment.

ococ overlap registered only; nothing reused.

Remaining: absent generator-attribute surface 0 (2,493/2,493
occurrences registered, 2,772/2,772 key occurrences
classified, semantics homed); absent
pub/private/variant/field-name/field-type/derive-set/cfg-arm/
serde-attribute 0; shallow pins 0.  Next layer not yet
censused: manual impl bodies.

Selftest round 35: `TMPDIR=~/workspace/.tmp-cache/protocol35/run
dune build -j 2 --build-dir ~/workspace/.tmp-cache/protocol35/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 2,002 ok, 0 FAIL,
"all self-checks passed" (+27 over round 34's 1,975).  The
first build had 3 compile errors in the new code (a comment
whose quoted text swallowed its terminator, a match branch
missing its second component, key_value returning one option
layer too few), fixed and rerun green; the selfcheck run
itself was slow under multi-line build contention (sqlite
child processes) but completed green.

## Round 36 — manual impl body layer (2026-12-25)

New census layer (the manual impl bodies named at the end of
round 35; shallow pins and absent pub/private/variant/
field-name/field-type/derive-set/cfg-arm/serde-attribute/
generator-attribute surfaces were already 0).  Method as
before: upstream codex 52baeae, owned crates protocol /
history / rollout / state / app-server-protocol / prompts +
the named utils subcrates; non-test .rs, #[cfg(test)] items
stripped with line numbers preserved, comments and string
literals masked.

Census: 840 manual impl blocks = 375 inherent + 465 trait,
1,913 depth-1 methods (inherent 1,386, trait 527), 59
associated types, 11 associated consts in 8 inherent impls,
503 distinct self types, 259 distinct trait texts over 42
trait heads (From 203, TryFrom 36, Display 34, Debug 26,
Deserialize 25, Default 23, Serialize 17, FromStr 10,
JsonSchema 9, Deref 7, Error/HasLegacyEvent 6,
ExperimentalApi 5, PartialEq/Read/ContextualUserFragment 4,
AsRef/DerefMut/Eq/PartialOrd/Drop/RolloutConfigView/Write 3,
Hash/Ord/Borrow/Visit/SessionModelIdStore/
SqliteWriteQueryExt 2, Mul/Visitor/MapAccess/Iterator/
RolloutFileVisitor/Seek/DbTelemetry/Clone/Layer/LogWriter/
SqlitePoolWriteExt/TypeVisitor/Formatter 1), 71 generic
impls, 4 where clauses, 3 macro templates, 0 unsafe /
negative impls.  By crate: protocol 357, app-server-protocol
213, state 80, rollout 64, history 53, prompts 22,
utils/path-uri 21, utils/model-facing-id 12,
utils/redacted-string 9, utils/string 4, utils/absolute-path
2, utils/output-truncation 2, utils/json-equality 1.  Macro
expansions are outside the 840 (v2_enum_from_core 21
instantiations = 42 impls, client_response_payload_from_impl
one From per client response variant, the ExperimentalApi
impl inside client_request_definitions); the 3 templates are
registered once.  Every impl is registered with crate/file/
line/header/kind/trait-head/self/methods
(`codex_manual_impl_registry_core.ml` 655 lines / 627
entries, `codex_manual_impl_registry_app_server.ml` 241 /
213), counts and registry agreement in
`codex_manual_impl_census.ml` (317 lines, 9 pins: totals,
kind/method splits, per-crate and trait-head censuses,
header-parser agreement on all 840, trait obligations
discharged on all 465), semantics in
`codex_manual_impl_surface.ml` (1,119 lines, 24 pins):
impl-header parser (generics with Fn() -> bool arrow bounds,
where clauses, trait/self split at angle depth 0, blanket
and macro-template detection), family classification, the
required-method obligation table per trait head (Eq/Error
may be empty), and the semantic bodies of the absent
cluster below.

Absent at round start: the common trait families (From/
TryFrom/Display/Debug/Deserialize/Default/Serialize/
JsonSchema, 373 impls) were already bodied as codecs,
constructors and display functions; the other 92 trait impls
over 33 heads had no exact (trait, self) home.  All 92 are
now bodied over modelled inputs, delegating to the
production body where one exists: FromStr 10 (AgentPath,
ProfileV2Name, ReasoningEffort, ThreadHistoryMode, the three
sandbox policies' JSON decisions, RateLimitReachedType,
ThreadSource feature fallback, ModelEnvironmentId padded-
canonical check), Deref/DerefMut/AsRef/Borrow 15 (target
table, CatalogModel Arc::make_mut clone-on-write decision),
PartialEq/Eq/PartialOrd/Ord/Hash 13 (ProfileWorkspaceRoot
display equality, ResponseItemId as_str identity, ToolName
(namespace, Some name) vs (name, None) tuple order,
SqliteConfig three-field equality, PathUri windows-identity
eq/hash, ConfigLayerSource precedence -10..50 with profile
User at 21), Error 6 (source() none/details/inner table),
Mul 1 (TruncationPolicy ceil-saturate), HasLegacyEvent 6
(begin/end dispatch tables, delta events none, EventMsg
forwarding set), ExperimentalApi 5 (Option/Vec/HashMap/
BTreeMap first-reason blankets), ContextualUserFragment 4
(role/kind/markers plus guardian policy/classifier body
composition), RolloutConfigView 3 (field/&T/Arc forwarding),
Visitor/MapAccess 2 (rejected-audio only for TurnComplete,
error_field reset per key), Read/Write/Seek/Iterator 9
(LimitedRead probe + FileTooLarge wording, CancellableReader
64KiB cap and check points, DiagnosticDecoder 60s report
gate, Source header capture, CountingWriter/JsonByteCounter
saturating counts, BoundedBuffer WriteZero, MeasuredLines
stop-before/after), Drop 3 (ReadMetrics outcome/tags,
maintenance unlock, WriterLockGuard coordination decision),
and DbTelemetry/RolloutFileVisitor/TypeVisitor/Clone/Layer/
LogWriter/Visit x2/SessionModelIdStore x2/SqlitePoolWriteExt/
SqliteWriteQueryExt x2/Formatter (histogram-boundary metric
names, visit control-flow order, sticky first error, shared
clone fields, on_event drop-reason table, record_* Display
forms, store contract split, busy-only retry, row decode
split, AsciiJsonFormatter \uXXXX surrogate escaping).

Production deviation found by the audit and fixed in place
(`codex_protocol_auxiliary_types.ml`): tool_name_qualified
inserted a dot between namespace and name; upstream Display
for ToolName concatenates directly (the namespace carries
its own separator) and renders the bare name for the default
or absent namespace.  Registered but not changed: HashMap's
ExperimentalApi blanket returns the first reason in hash
iteration order upstream (unspecified); the model takes the
caller's order.

ococ overlap registered only; nothing reused.

Remaining: absent manual-impl surface 0 (840/840 registered,
92/92 absent-cluster impls homed); absent pub/private/
variant/field-name/field-type/derive-set/cfg-arm/serde-
attribute/generator-attribute 0; shallow pins 0.  No
registered next layer remains in the protocol census stack;
further depth would be a new layer definition (e.g.
per-method signature tables, inherent-method body occurrence
census).

Selftest round 36: `TMPDIR=~/workspace/.tmp-cache/protocol36/run
dune build -j 2 --build-dir ~/workspace/.tmp-cache/protocol36/build
occx/lib/protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 2,037 ok, 0 FAIL,
"all self-checks passed" (+35 over round 35's 2,002).  The
first run had 1 FAIL (trait-head count pinned as 41, actual
42 heads; registry and census table were right), fixed and
rerun green.

## Round 37 — method signature layer (2026-12-25)

New census layer (the per-method signature tables named at
the end of round 36; shallow pins and absent pub/private/
variant/field-name/field-type/derive-set/cfg-arm/serde-
attribute/generator-attribute/manual-impl surfaces were
already 0).  Method as before: upstream codex 52baeae,
owned crates protocol / history / rollout / state /
app-server-protocol / prompts + the named utils subcrates;
non-test .rs, #[cfg(test)] items stripped, comments and
string/raw-string literals masked.  The layer is every
depth-1 method of the 840 manual impl blocks, with its
full normalized signature.

Census: 1,985 methods = 1,458 inherent + 527 trait.  This
corrects round 36's 1,913 denominator: its extractor
missed the 19 const fn methods, 19 further PathUri methods
after a raw-string literal (r"\\") its masker mishandled,
and 3 ordinary methods (FileUpdateChange::display_label/
diff_body, Json::compare_fields), and did not expand the
31 CodexErr constructors generated by the two macros
invoked inside impl CodexErr (registered here with
expanded signatures and invocation lines).  The round-36
files are left as the historical record; this census
carries the corrected denominator.  Visibility: pub 1,082
(all inherent), pub(crate) 78, pub(super) 41, private 784
(257 inherent + all 527 trait methods).  Qualifiers:
async 231 (state 194, rollout 37), const 19, unsafe 0.
Receivers: &self 911, &mut self 229, self 121, mut self
59, self: &Arc<Self> 4, none 661.  Generic methods 78,
where clauses 34, impl Trait in a parameter 48, dyn
anywhere 23, attributes on 46 methods (78 occurrences).
Return shapes: Self 518, Result-like 517, Option 209,
unit 182, reference 115, impl Trait 16, other 428.
Arguments excluding receiver: 0/1/2/3/4/5/6 in
707/937/223/68/29/11/3 methods, 8-14 in 7.  1,262
distinct names, 1,671 distinct signatures.  By crate:
protocol 764, app-server-protocol 344, state 334, rollout
189, history 131, prompts 82, utils/path-uri 79,
utils/model-facing-id 24, utils/absolute-path 17,
utils/redacted-string 8, utils/string 6,
utils/json-equality 5, utils/output-truncation 2.  Every
method is registered with crate/file/line/impl-line/kind/
trait-head/self/name/signature/attributes
(`codex_method_signature_registry_core.ml` 1,674 lines /
1,641 entries, `codex_method_signature_registry_app_
server.ml` 377 / 344), counts and registry agreement in
`codex_method_signature_census.ml` (363 lines, 13 pins:
totals, denominator correction, per-crate, parser
agreement on all 1,985, visibility/qualifier/receiver/
return-shape/arg-count censuses, distinct counts, absent
registry), semantics in `codex_method_signature_
surface.ml` (741 lines, 24 pins): signature parser
(visibility, const/async/unsafe qualifiers, generics with
Fn-bound arrows, receiver classification incl. lifetime
and typed &Arc<Self> receivers, top-level where split),
visibility reach, call form (associated path vs method),
receiver consumption/mutable borrow, qualifier evaluation
(async = future until polled, const = const-context
allowed, const+async never combine), return-shape and
parameter-shape classification (impl Trait, dyn, mut
bindings, the one destructuring parameter), and the
absent-cluster bodies below.

Absent at round start: 36 pub inherent methods whose
names occurred in occx only as registry classifications
(Builder_setter and kin) with no bodied home.  All 36 are
now homed: ToolName::with_default_namespace, 5
TurnInputRequest with_* setters, TextElement::
set_placeholder in protocol and app-server-protocol, 13
RolloutRecorderParams with_* setters, 13
ThreadMetadataBuilder with_* setters, and as_path on
AbsolutePathBuf and LegacyAppPathString.  Non-plain
semantics transcribed: every RolloutRecorderParams
setter is a no-op on the Resume variant, with_rollout_id
and with_initial_window_id wrap in Some, with_creator
writes three fields; with_responses_metadata and
with_responses_metadata_patch write the replacement and
patch subfields independently; with_default_namespace
fills "functions" only when the namespace is absent or
empty.  (CodexErr::downcast_ref, the 37th name-absent
candidate, was already bodied in
codex_pubfn_census_audit.ml.)

Production deviation found by the audit and fixed in
place (`codex_protocol_auxiliary_types.ml`):
tool_name_with_default_namespace and
tool_name_is_default_namespace were absent as production
bodies (the default-namespace test existed only inline in
tool_name_qualified); both are now production functions
and tool_name_qualified goes through the latter, with
unchanged rendering.

ococ overlap registered only; nothing reused.

Remaining: absent method-signature surface 0 (1,985/1,985
methods registered with signatures, 36/36 absent-cluster
methods homed); absent pub/private/variant/field-name/
field-type/derive-set/cfg-arm/serde-attribute/generator-
attribute/manual-impl 0; shallow pins 0.  Next layer not
yet censused: inherent-method body occurrence census
(named at the end of round 36).

Selftest round 37: `TMPDIR=~/workspace/.tmp-cache/
protocol37/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol37/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 2,076 ok, 0 FAIL,
"all self-checks passed" (+39 over round 36's 2,037:
24 surface pins + 13 census pins + 2 pin-count checks).

## Round 38 — inherent-method body occurrence layer (2026-12-25)

New census layer (the inherent-method body occurrence
census named at the end of rounds 36 and 37; shallow
pins and absent pub/private/variant/field-name/
field-type/derive-set/cfg-arm/serde-attribute/
generator-attribute/manual-impl/method-signature
surfaces were already 0).  Method as before: upstream
codex 52baeae, owned crates protocol / history /
rollout / state / app-server-protocol / prompts + the
named utils subcrates; each body is the textual span
between the method's braces in masked source (comments
and string/raw-string/char literals masked), counted
once as written.  13 bodies sit inside macro_rules
definitions (the ClientRequest/ServerRequest
generators in app-server-protocol common.rs and one in
v2/shared.rs) and are counted as written, not per
expansion; nested invocations are their own
occurrences; the 31 CodexErr macro-generated items are
counted from their expanded bodies (14 associated-const
initializers, 17 tuple-constructor fn bodies).

Census: 1,458 inherent bodies (1,414 source + 13
macro-definition + 14 expanded-const + 17
expanded-tuple-fn), 21,597 body-span lines (median 8,
largest FileSystemSandboxPolicy::writable_roots 381;
buckets 1:31, 2-5:457, 6-10:412, 11-25:353, 26-50:138,
51-100:49, 100+:18), 5,457 primary-lens occurrences:
let 1,738, macro 324, if 840, match 366, for 141,
while 9, loop 7, return 446, break 14, continue 42,
question ([?]) 961, await 557, async block 8, unsafe
4.  Secondary overlapping lenses, registered not in
the primary total: let mut 245, if-let 211, while-let
3, let-else approx 96, semicolons 3,204, match arms
1,215, method calls 7,194, clone 484, to_string 209,
unwrap 0, expect 0, closure approx 953, move closures
12, else 258.  The primary total is an occurrence sum
across lenses, not a partition (if-let counts in let
and if, while-let in let and while, else-if in if);
subset lenses register inside their parent.  The [?]
audit: all 961 follow an expression (566 after [)],
367 after an identifier, 2 the second [?] of [??]),
none is a [?Sized] bound.  closure approx counts a
[|...|] head after [= ( , : ;] or return on one line
and is labelled approximate; let-else approx counts a
let whose [else {] follows in the same statement head.
unwrap/expect are exact zero lenses, and panic!/
todo!/unimplemented! never occur.  549 bodies carry no
primary occurrence, 774 no semicolon (single tail
expression), 207 carry the macro occurrences (max 7 in
one body).  Per crate (methods/span/primary/macro):
protocol 566/6,549/1,077/115, state 294/6,660/2,263/79,
app-server-protocol 185/2,702/551/35, rollout
151/2,463/730/52, history 92/1,226/246/5, prompts
60/771/108/5, utils/path-uri 66/869/344/26,
utils/model-facing-id 19/125/30/2,
utils/absolute-path 17/120/42/4, utils/json-equality
5/96/65/1, utils/output-truncation 1/6/1/0,
utils/string 1/7/0/0, utils/redacted-string 1/3/0/0.
Every body is registered with crate/file/method line/
self/name/body span/kind and its 28 lens counts
(`codex_inherent_body_registry_core.ml` 1,314 lines /
1,273 entries, `codex_inherent_body_registry_app_
server.ml` 226 / 185), counts and registry agreement
(incl. agreement with the round-37 signature registry)
in `codex_inherent_body_census.ml` (14 pins).

First bodied cluster: the macro lens, all 324
occurrences in 207 bodies over 24 distinct paths
(matches 103, format 52, vec 42, ensure 20, warn 17,
anyhow::bail 17, cfg 15, anyhow::anyhow 13,
unreachable 8, error 6, tracing::warn 6,
serde_json::json 4, format_description 4,
tracing::error 3, trace 3, debug_assert 3, env 1,
tracing::debug 1, info 1, anyhow::ensure 1,
tokio::select 1, include_str 1, assert 1,
serialization_scope_expr 1; delimiters paren 281,
bracket 42 -- every vec! -- brace 1, the select!).
Every occurrence is registered verbatim (whitespace
outside string literals collapsed) in
`codex_inherent_body_macro_registry.ml` (348 lines /
324 entries) with per-method agreement against the
body registry; semantics in
`codex_inherent_body_surface.ml` (24 pins): lens
registry and occurrence classes, invocation parsing
(string/raw-string/turbofish-aware argument splitting),
family classification, matches scrutinee/pattern/
guard/alternatives/rest, cfg predicate evaluation
(all/any/not, name and name=value facts), format
placeholders (positional/named captures/debug,
escaped braces), vec element/repeat form, ensure
pass/bail, bail/anyhow error construction,
unreachable/assert/debug_assert panic decisions,
tracing levels, json shape, select arms, and
compile-time env/include_str/format_description
arguments.

Production deviation found by the audit and fixed in
place: round 37 had registered the 14 CodexErr unit
constructors as [pub fn Name() -> Self] with
allow(non_snake_case); upstream they are associated
consts ([pub const Name: Self], allow(non_upper_case_
globals)) from codex_err_unit_constructors!.  Registry
entries corrected, the signature parser now carries
ms_is_associated_const with the const type as ms_return
(so the Self return-shape count is unchanged), and the
round-37 census const count is corrected to 33 = 19
const fn + 14 associated consts.

ococ overlap registered only; nothing reused.

Remaining: primary body occurrences 5,133 of 5,457
(macro lens 324/324 bodied; let 1,738, if 840, match
366, for 141, while 9, loop 7, return 446, break 14,
continue 42, question 961, await 557, async block 8,
unsafe 4 remain, registered by lens), plus the
secondary overlapping lenses; absent pub/private/
variant/field-name/field-type/derive-set/cfg-arm/
serde-attribute/generator-attribute/manual-impl/
method-signature 0; shallow pins 0.  Next cluster:
the let/if/match control-flow lenses or the abrupt-
transfer lenses (return/break/continue/[?]).

Selftest round 38: `TMPDIR=~/workspace/.tmp-cache/
protocol38/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol38/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean (one
syntax error on the OCaml keyword [method] as a
variable name, fixed; the toolchain disappeared once
mid-round and was restored from cache); full protocol
selfcheck run (not a subset): 2,117 ok, 0 FAIL,
"all self-checks passed" (+41 over round 37's 2,076:
24 surface pins + 14 census pins + 2 pin-count checks
+ 1 associated-const correction pin).

## Round 39 — inherent-body iteration / abrupt-transfer cluster (2026-12-25)

Second bodied cluster of the round-38 body occurrence
layer: six primary lenses cleared whole as one cluster
-- the iteration family (for 141, while 9, loop 7) and
the abrupt-transfer family without the question lens
(return 446, break 14, continue 42), 659 occurrences in
286 of the 1,458 inherent bodies (per-keyword bodies:
for 98, while 7, loop 6, return 243, break 10, continue
21; per crate: protocol 195, state 162, rollout 108,
app-server-protocol 60, utils/path-uri 57, history 53,
utils/absolute-path 9, utils/json-equality 8,
utils/model-facing-id 4, prompts 3, none in
utils/string, utils/output-truncation or
utils/redacted-string).  Every occurrence is registered
verbatim (whitespace outside string literals collapsed,
comments removed; loop headers to their body brace,
transfers to their semicolon or match-arm comma) in
`codex_inherent_body_loop_transfer_registry.ml` (692
lines / 659 entries) with per-method agreement against
the round-38 body registry lens counts; semantics in
`codex_inherent_body_loop_transfer_surface.ml` (22
pins), counts in
`codex_inherent_body_loop_transfer_census.ml` (10
pins).

Corpus shape, audited occurrence by occurrence: no
loop carries a label and no break/continue names one,
so every break/continue targets the innermost loop;
every break/continue is bare; returns are bare (unit)
44, semicolon-terminated 422, match-arm-comma 24
(break 12/2, continue 39/3).  Return values classify
Ok 121, Err 87, None 61, bare 44, bool 44, plain
expression 23, self/Self 20, path 18, Some 16, struct
literal 4, parenthesised 4, macro 2, if/match
conditional 2, tuple constructor 0.  For patterns are
a single identifier 121 or a pair destructure 20;
iterables borrow shared 27, mutably 9, by value 105
(one range, `0..4`).  While splits while-let 3
(agreeing with the round-38 secondary while_let lens)
and plain condition 6; the 7 plain loops sit in
rollout (5) and state (2).  Semantics bodied:
loop-header parsing (for pattern/iterable split at the
top-level `in`, while-let pattern/scrutinee, plain
condition), transfer parsing (label and value),
return-value classification, pattern/iterable shape,
transfer-target resolution over a loop-nesting stack,
and the control-flow execution model (sequencing
short-circuits on abrupt transfer; a loop consumes its
own break/continue; return propagates through loops;
while tests before the first iteration; while-let ends
on pattern mismatch; plain loop exits only via
break/return/question).

No production deviation found this round; the one
extraction discrepancy (PathUri::for_file_link return
count) was an audit-tool masking bug on a zero-hash
raw string, not an upstream or registry error -- the
registry count 4 was correct.  ococ overlap registered
only; nothing reused.

Remaining: primary body occurrences 4,474 of 5,457
(macro 324 and loop/transfer 659 bodied; let 1,738,
if 840, match 366, question 961, await 557, async
block 8, unsafe 4 remain, registered by lens), a raw
occurrence sum across lenses including already-bodied
assert occurrences with no equivalent deduction, plus
the secondary overlapping lenses; absent
pub/private/variant/field-name/field-type/derive-set/
cfg-arm/serde-attribute/generator-attribute/
manual-impl/method-signature 0; shallow pins 0.  Next
cluster: the let/if/match binding and branch lenses,
or the question/await effect lenses.

Selftest round 39: `TMPDIR=~/workspace/.tmp-cache/
protocol39/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol39/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run (not a subset): 2,151 ok,
0 FAIL, "all self-checks passed" (+34 over round 38's
2,117: 22 surface pins + 10 census pins + 2 pin-count
checks).

## Round 40 — inherent-body effect cluster (2026-12-25)

Third bodied cluster of the round-38 body occurrence
layer: three primary lenses cleared whole as one
cluster -- the async-effect family (await 557, async
block 8) and the unsafe-effect lens (unsafe 4), 569
occurrences in 230 of the 1,458 inherent bodies (per
keyword bodies: await 230, async block 8, unsafe 2;
per crate: state 488, rollout 81, and none in
protocol, app-server-protocol, history, prompts or
the named utils subcrates -- the async surface of the
owned crates is concentrated in the SQLite runtime
and the rollout recorder).  Every occurrence is
registered verbatim (whitespace outside string
literals collapsed, comments removed) in
`codex_inherent_body_effect_registry.ml` (608 lines /
569 entries) with per-method agreement against the
round-38 body registry lens counts; semantics in
`codex_inherent_body_effect_surface.ml` (22 pins),
counts in `codex_inherent_body_effect_census.ml` (12
pins).  For await the registered text is the awaited
receiver expression plus `.await` (receiver recovered
by backward postfix parsing, so chained
`x.await?.y().await` and async-block receivers are
whole) and the form is what follows the site; for an
async or unsafe block the text is the whole block.

Corpus shape, audited occurrence by occurrence: every
await is postfix `.await`; following forms are
question 363 (the `await?` idiom, whose `?` also sits
in the question lens and is not deducted from it),
close brace 66, semicolon 55, chained call 43
(map_err 27, context 6, map 3, is_ok/is_ok_and 2
each, cloned/take/insert 1 each), open brace 23
(match/if scrutinee), comma 3, close paren 2, else 2.
Receivers are a call 547, an async block 3, or a bare
identifier 7 (rx 3, result/rx_done/done/handle 1
each); roots are local 203, sqlx:: 155, self 136,
other path 23, Self:: 20, tokio:: 17, async block 3.
Final call names over 153 distinct names are led by
execute 50, execute_with_busy_retry 46, commit 42,
fetch_optional 35, fetch_all 28, close 27,
begin_immediate 21, fetch_one 18, rollback 12 -- the
transaction lifecycle and the sqlx query verbs
dominate; the busiest body awaits 17 times
(StateRuntime::init_inner).  The 8 async blocks split
plain 5 / move 3 and by disposition: all 3 move
blocks are spawned (rollout writer, logs maintenance,
SQLite reclamation), 3 plain blocks are awaited in
place (compression reader, two NFS-migration
inspections), 2 are closure factories (get_or_try_init
v2 memory store, the connect closure handed to
retry_on_busy).  18 awaits and all 4 unsafe blocks sit
inside async blocks; no await sits inside an unsafe
block.  The 4 unsafe blocks are all in
state/src/nfs_migration.rs in 2 bodies, each
immediately preceded by a SAFETY comment: two
libsqlite3_sys FFI calls (sqlite3_file_control,
sqlite3_db_config), one raw dereference (the pMethods
field read), one xRead function-pointer call.
Semantics bodied: await-site/async-block/unsafe-block
parsing, receiver shape/root and final-call naming
(string- and raw-string-aware, so SQL receivers parse
whole), capture and disposition semantics (move =
by-value capture for spawned 'static tasks; plain =
borrowed, awaited or factory-called), unsafe proof
obligations per content class, and the future
execution model (async block lazy until first poll;
await suspends on Pending and resumes with the Ready
value; `await?` propagates Err as an early return;
a chained call applies only to the Ready value;
dropping a suspended future cancels it; polling after
Ready is a contract violation).

No production deviation found this round; the one
extraction discrepancy (chained `x.await?.y().await`
receivers initially truncated at the inner `?`) was
an audit-tool parsing bug, fixed before registration
-- the registry counts agreed with the round-38 lens
counts throughout.  ococ overlap registered only;
nothing reused.

Remaining: primary body occurrences 3,905 of 5,457
(macro 324, loop/transfer 659 and effect 569 bodied;
let 1,738, if 840, match 366, question 961 remain,
registered by lens), a raw occurrence sum across
lenses including already-bodied assert occurrences
with no equivalent deduction, plus the secondary
overlapping lenses; absent pub/private/variant/
field-name/field-type/derive-set/cfg-arm/serde-
attribute/generator-attribute/manual-impl/method-
signature 0; shallow pins 0.  Next cluster: the
let/if/match binding and branch lenses, or the
question lens.

Selftest round 40: `TMPDIR=~/workspace/.tmp-cache/
protocol40 dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol40/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean (one
nested-comment syntax error in a variant comment,
fixed; a first selfcheck run died on the full /tmp
tmpfs and was rerun with TMPDIR in the workspace);
full protocol selfcheck run (not a subset): 2,187 ok,
0 FAIL, "all self-checks passed" (+36 over round 39's
2,151: 22 surface pins + 12 census pins + 2 pin-count
checks).

## Round 41 — inherent-body match cluster (2026-12-25)

Fourth bodied cluster of the round-38 body occurrence
layer: one primary lens cleared whole -- the match
lens, 366 occurrences in 300 of the 1,458 inherent
bodies (per crate: protocol 162, app-server-protocol
61, rollout 51, history 37, state 33, utils/path-uri
11, prompts 6, utils/json-equality 2,
utils/model-facing-id 2, utils/absolute-path 1, none
in utils/string, utils/output-truncation or
utils/redacted-string; 353 in source bodies, 13 in
macro_rules definition bodies).  Every occurrence is
registered verbatim as the whole match expression
(whitespace outside string literals collapsed,
comments removed) in
`codex_inherent_body_match_registry.ml` (404 lines /
366 entries) with per-method agreement against the
round-38 body registry match counts and per-body arm
agreement against its secondary match_arm counts;
semantics in `codex_inherent_body_match_surface.ml`
(22 pins), counts in
`codex_inherent_body_match_census.ml` (12 pins).

Corpus shape, audited occurrence by occurrence: the
13 macro-definition matches are 12 single repetition
arms `$(Pattern => body,)*` (11 in
app-server-protocol common.rs, 1 in v2/shared.rs),
counted as written, so 1 arm each however many
variants they expand to, plus into_client_response
with a repetition arm and 2 concrete arms; the other
6 single-arm matches are source matches.  Arm counts
as written: 1 arm 18, 2 arms 193, 3 arms 82, 4 arms
34, 5 arms 11, 6 arms 7, 7 arms 6, then a tail to
the widest 43 (ThreadHistoryBuilder::handle_event);
1,213 arms in all, 240 with a block body.  That
accounts for the secondary match_arm lens (1,215)
whole: 1,213 arms in these matches plus the 2
tokio::select! arms in SqliteReclamationWorker::
spawn, the one body with match arms but no match
keyword.  The busiest body matches 6 times
(StateRuntime::init_inner); 42 matches sit inside
another match, 2 at nesting depth 2.  Scrutinees:
self 125, bare identifier 120 (item 16, part 8,
value/c 7 each), reference 37, method call 34, field
path 21, plain call 15, tuple 11, `?` propagation 3
-- the match is overwhelmingly over a value already
in hand.  Arm patterns: tuple variant 359, plain
path 313, struct variant 207, or-pattern 128,
wildcard 76, string literal 51, binding-or-const 30,
tuple 30, macro metavariable 13, at-binding 2, slice
1, numeric literal 3 (0, 1 and the 2.. range); 197
arms carry a `..` rest, 46 arms in 39 matches carry
a guard, no arm uses a ref or mut binding (match
ergonomics does that work).  Commonest patterns:
wildcard 76, Err(err) 28, None 27 -- the
Result/Option two-arm match is the idiom of the
owned crates.  Semantics bodied: match-expression
parsing (scrutinee, arm segmentation into
pattern/guard/body, macro-repetition arms,
literal-aware scanning), scrutinee and pattern shape
classification, catch-all/unreachable-arm detection,
and the evaluation model (arms in written order,
first pattern match with holding guard wins, failing
guard falls through, bindings in scope in guard and
body, no catch-all means compiler-checked
exhaustiveness rather than a default arm).

No production deviation found this round; the two
extraction discrepancies were audit-tool bugs fixed
before registration (a raw string without hashes,
`r"\\?\"`, desynchronising the masker in
utils/path-uri, and string-literal patterns being
skipped as masked whitespace in arm segmentation) --
the registry counts agreed with the round-38 lens
counts throughout.  ococ overlap registered only;
nothing reused.

Remaining: primary body occurrences 3,539 of 5,457
(macro 324, loop/transfer 659, effect 569 and match
366 bodied; let 1,738, if 840, question 961 remain,
registered by lens), a raw occurrence sum across
lenses including already-bodied assert occurrences
with no equivalent deduction, plus the secondary
overlapping lenses (match_arm now accounted for
whole, above); absent pub/private/variant/field-
name/field-type/derive-set/cfg-arm/serde-attribute/
generator-attribute/manual-impl/method-signature 0;
shallow pins 0.  Next cluster: the let/if binding
and branch lenses, or the question lens.

Selftest round 41: `TMPDIR=~/workspace/.tmp-cache/
protocol41/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol41/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean (one
unbound-value error for a non-recursive literal
scanner, fixed); full protocol selfcheck run (not a
subset): 2,223 ok, 0 FAIL, "all self-checks passed"
(+36 over round 40's 2,187: 22 surface pins + 12
census pins + 2 pin-count checks).

## Round 42 — inherent-body question (state) cluster (2026-12-25)

Fifth bodied cluster of the round-38 body occurrence
layer: the question lens bodied in part -- its state
cluster, 642 of 961 occurrences in 168 of state's 294
inherent bodies, 31 files (runtime/memories.rs 92,
runtime/projects.rs 68, runtime/threads.rs 61,
nfs_migration.rs 47, nfs_migration/replacement.rs 41,
model/thread_metadata.rs 39,
runtime/thread_attachments.rs 38,
sqlite/rollout_images.rs 30, runtime/logs.rs 24,
runtime/goals.rs 19, runtime/queued_items.rs 18,
runtime/thread_section_order.rs 17,
runtime/external_agent_config_imports.rs 16,
sqlite.rs 14, sqlite/private.rs 14, runtime.rs 11,
runtime/remote_control.rs 11, runtime/backfill.rs 10,
runtime/guardian_feedback.rs 10,
model/thread_goal.rs 9, runtime/memory_versions.rs 9,
runtime/thread_sections.rs 8,
model/rollout_migration_state.rs 6,
runtime/model_ids.rs 6, runtime/thread_read_state.rs
6, model/backfill_state.rs 5,
runtime/rollout_migration.rs 5, model/queued_item.rs
4, runtime/memory_readiness.rs 2,
runtime/thread_metadata.rs 1, sqlite/validation.rs 1).
Every occurrence is registered verbatim as the operand
expression plus its `?` (whitespace outside string
literals collapsed, comments removed) in
`codex_inherent_body_question_registry.ml` (712 lines /
642 entries) with per-method agreement against the
round-38 body registry question counts for state
bodies and zero entries outside state; semantics in
`codex_inherent_body_question_surface.ml` (22 pins),
counts in `codex_inherent_body_question_census.ml`
(12 pins).  The keyword records the enclosing method's
error family: question_anyhow 597 in 155 bodies
returning anyhow::Result (the model files' bare
`Result` included), question_io 45 in 13 bodies
returning io::Result; no state body propagates an
Option.

Corpus shape, audited occurrence by occurrence:
operand await 339 (`.await?` is over half the cluster
-- async database work), method call 199, plain/path
call 94, bare identifier 10; no field, index, block or
double-`??` operand in state (the lens's 2 double
propagations sit outside it).  Continuation:
semicolon 426, comma 89 (struct field or argument),
chain 47, close_paren 39, open_brace 22 (if/while
condition), close_brace 9 (tail), else 4 (let-else,
the `?` runs before the divergence test), logic 2,
assign 2, operator 2.  Commonest callee try_get 108
(sqlx row column reads; 38 in ThreadRow::try_from_row,
the busiest body), then regular_file_exists 18,
try_from 17, context 16, map_err 15, transpose 9;
context and map_err are the error-shaping wrappers
immediately before propagation (anyhow layer versus
conversion into the io family), transpose turns
Option<Result> into Result<Option> so `?` propagates
the inner error.  154 operands are sqlx:: query
chains.  Semantics bodied: operand/continuation
classification, turbofish-aware callee naming, and
the evaluation model (evaluate once; Ok continues at
the continuation, Err returns at once with
Err(From::from(e)) and the rest of the statement and
body never runs; anyhow From preserves the source
chain, io propagates only io::Error so other errors
are converted first; the Option form is modelled but
does not occur in this cluster).

No production deviation found this round; the
extraction discrepancies were audit-tool bugs fixed
before registration (path `::` and turbofish `::<...>`
truncating operands, a preceding if/for block being
absorbed into the next statement's operand, and block
comments surviving into two texts) -- the registry
counts agreed with the round-38 lens counts
throughout.  ococ overlap registered only; nothing
reused.

Remaining: primary body occurrences 2,897 of 5,457
(macro 324, loop/transfer 659, effect 569, match 366
and state question 642 bodied; let 1,738, if 840,
question 319 remain, registered by lens), a raw
occurrence sum across lenses including already-bodied
assert occurrences with no equivalent deduction, plus
the secondary overlapping lenses; absent
pub/private/variant/field-name/field-type/derive-set/
cfg-arm/serde-attribute/generator-attribute/
manual-impl/method-signature 0; shallow pins 0.
Next cluster: the let/if binding and branch lenses, or
the remaining 319 question occurrences outside state.

Selftest round 42: `TMPDIR=~/workspace/.tmp-cache/
protocol42 dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol42/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean (the
toolchain had disappeared again and the dpkg lock was
held by a system apt run for over ten minutes, so the
build used the cached debs extracted to a local prefix
-- same OCaml 4.14.1 / dune 3.14.0 -- while waiting;
the system toolchain was restored during the run);
full protocol selfcheck run (not a subset): 2,259 ok,
0 FAIL, "all self-checks passed" (+36 over round 41's
2,223: 22 surface pins + 12 census pins + 2 pin-count
checks; one census pin initially carried the
pre-turbofish-fix try_get count 96 for the audited
108, corrected in census, surface and this ledger).

## Round 43 — inherent-body let (protocol/rollout) cluster (2026-12-25)

Sixth bodied cluster of the round-38 body occurrence
layer: the let lens bodied in part -- its protocol
and rollout cluster, 558 of 1,738 occurrences in 210
inherent bodies (protocol 341 in 132 bodies over 24
files, permissions.rs 114, models/executed_tool_calls.rs
42, models.rs 33, protocol.rs 25; rollout 217 in 78
bodies over 17 files, recorder.rs 99,
rollout_reference_index.rs and writer_lock.rs 16
each, compression.rs and persistence_metrics.rs 15
each; busiest body FileSystemSandboxPolicy::
writable_roots, 42).  Every occurrence is registered
verbatim as the let text to its terminator (semicolon
464, body brace 81, chain && 12, match-guard fat
arrow 1; whitespace outside string literals
collapsed, comments removed) in
`codex_inherent_body_let_registry.ml` (623 lines /
558 entries) with per-method agreement against the
round-38 body registry let counts for protocol and
rollout bodies and zero entries elsewhere; semantics
in `codex_inherent_body_let_surface.ml` (22 pins),
counts in `codex_inherent_body_let_census.ml` (12
pins).  The keyword records the binding context:
let_statement 408, let_else 56, if_let 79, let_chain
12 (eleven in if conditions, one in a match guard),
while_let 3.

Corpus shape, audited occurrence by occurrence:
context and pattern shape agree without exception --
every refutable context (if, while, chain, else)
binds a tuple_variant (124, Some 99, Ok 12, Err 6)
or struct_pattern (26, Self::Create 13), while a
plain statement binds an ident (365), tuple (31),
wildcard (9, eight metrics emissions and one awaited
completion signal) or irrefutable struct_pattern
(3); no or, at, reference, slice, path, literal or
range pattern occurs, 18 struct patterns carry a
rest and 4 bind a mut inside.  Every let mut (79)
and type annotation (22) is on a plain statement.
Initializers: method_call 199, call 92 (callees new
30, collect 21, 118 distinct names), question 68,
reference 40, ident 30, match 30, if 20, operator 17
(a top-level operator outranks a macro, call or
unary head), field 12, struct_literal 11, await 11
(all rollout), literal 11, macro 8, closure 5, path
1, async_block 1, array 1, unary 1.  Of the 56
let-else else blocks, 43 head with return, 7 with
continue, 2 reach break and the rest assign or call
before returning: every one diverges.  Semantics
bodied: literal-aware site parsing (pattern,
initializer, mutability, annotation, else), pattern
and initializer classification with parser agreement
over the whole registry, and the evaluation model
(initializer once, then match; statement irrefutable,
refutable contexts skip, end, short-circuit or
diverge; mut governs reassignment; wildcard drops
at once; shadowed bindings live to scope end).

No production deviation found this round; the
extraction discrepancies were audit-tool bugs fixed
before registration (a struct pattern brace read as
the condition body brace, a closure parameter comma
read as a terminator, else and as matched inside
unwrap_or_else and has-style identifiers, and false
initializers first classified as ident), and the
round-38 let_else secondary lens was approximate: it
registers 51 for this cluster against the exact 56
(three struct-pattern let-elses, one long awaited
initializer, one in bound_executed_tool_calls_with_
budget), now superseded by the exact count while the
if_let, while_let and let_mut secondary lenses agree
body for body.  ococ overlap registered only;
nothing reused.

Remaining: primary body occurrences 2,339 of 5,457
(macro 324, loop/transfer 659, effect 569, match
366, state question 642 and protocol/rollout let
558 bodied; let 1,180, if 840, question 319 remain,
registered by lens), a raw occurrence sum across
lenses including already-bodied assert occurrences
with no equivalent deduction, plus the secondary
overlapping lenses; absent pub/private/variant/
field-name/field-type/derive-set/cfg-arm/serde-
attribute/generator-attribute/manual-impl/method-
signature 0; shallow pins 0.  Next cluster: the
state let cluster (628), the if lens, or the
remaining 319 question occurrences outside state.

Selftest round 43: `TMPDIR=~/workspace/.tmp-cache/
protocol43/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol43/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean (one
census list bracket typo and the parser word-boundary
fixes above); full protocol selfcheck run (not a
subset): 2,295 ok, 0 FAIL, "all self-checks passed"
(+36 over round 42's 2,259: 22 surface pins + 12
census pins + 2 pin-count checks).

## Round 44 — inherent-body let (residual) cluster (2026-12-25)

Seventh bodied cluster of the round-38 body occurrence
layer: the let lens bodied further -- every remaining
crate except state, 552 of 1,738 occurrences in 174
inherent bodies (app-server-protocol 264,
thread_history.rs 180; utils/path-uri 108, lib.rs 67;
history 85; prompts 48; utils/json-equality 17;
utils/absolute-path 15; utils/model-facing-id 14;
utils/output-truncation 1; busiest body
ThreadHistoryBuilder::build_user_inputs, 18).  With
round 43's protocol/rollout cluster (558) the let lens
is bodied except state (628).  Every occurrence is
registered verbatim as the let text to its terminator
(semicolon 451, body brace 79, chain && 22; whitespace
outside string literals collapsed, comments removed)
in `codex_inherent_body_let_residual_registry.ml` (610
lines / 552 entries) with per-method agreement against
the round-38 body registry let counts for the eight
crates and zero entries elsewhere; semantics in
`codex_inherent_body_let_residual_surface.ml` (22
pins), counts in
`codex_inherent_body_let_residual_census.ml` (12
pins).  The keyword records the binding context:
let_statement 412, if_let 81, let_else 39, let_chain
20, while_let 0 -- no while-let and no await
initializer in this cluster (the await lens over these
crates is 0).

Corpus shape, audited occurrence by occurrence:
pattern ident 387, tuple_variant 118 (Some 105, Ok 6),
tuple 23, struct_pattern 20, slice 3, wildcard 1 (let
_ = params;).  Round 43's context/pattern agreement
mostly holds, with three audited exceptions new to
this cluster: the three slice patterns are all
let-else (let [ContentItem::InputText { text }] =
content.as_slice() else { return None; } in history),
one if-let binds a refutable tuple (let (Some(path),
None) = (foreign, &image.saved_path_uri)), and two
plain statements bind irrefutable variant patterns
(let Key(key) = keys.next()?.ok()?; and let
CoreRealtimeItem { .. } = item;).  17 struct patterns
carry a rest and 3 bind a mut inside; every let mut
(58) and type annotation (7) is on a plain statement.
Initializers: method_call 220, call 92 (callees led by
and_then 16, collect 12, new 11, unwrap_or 10 over 129
distinct names), question 63, ident 32, reference 27,
match 24, if 22, struct_literal 19, operator 15, macro
8 (matches 4, json 2), closure 7, block 7 (the
cfg-split path_bytes blocks and thread_history's
existing_item_change blocks), field 6, literal 6,
tuple 3, array 1.  Continuation chain_and 22 against
let_chain 20: four && are followed by a boolean
conjunct and two let chains follow one.  Of the 39
let-else else blocks, 30 head with return, 5 reach
continue, 1 breaks and 3 diverge by unreachable!:
every one diverges.  Semantics bodied: round 43's
site parser and evaluation model reused, with two
production deviations fixed in the residual surface
without touching round 43's registry or pins -- a
tuple initializer (3 sites) was classified other
because the call branch claimed every initializer
ending in ) first, now a parenthesised initializer
with a top-level comma is a tuple; and an else block
diverging by unreachable! (3 sites) was not recognised
as diverging, now unreachable!/panic! diverge and the
divergence is named.  The round-38 let_else secondary
lens was again approximate: it registers 24 for this
cluster against the exact 39 (slice and struct
let-elses and long initializers), now superseded by
the exact count while the if_let, while_let and
let_mut secondary lenses agree body for body.  ococ
overlap registered only; nothing reused.

Remaining: primary body occurrences 1,787 of 5,457
(macro 324, loop/transfer 659, effect 569, match 366,
state question 642, protocol/rollout let 558 and
residual let 552 bodied; let 628, if 840, question 319
remain, registered by lens), a raw occurrence sum
across lenses including already-bodied assert
occurrences with no equivalent deduction, plus the
secondary overlapping lenses; absent
pub/private/variant/field-name/field-type/derive-set/
cfg-arm/serde-attribute/generator-attribute/
manual-impl/method-signature 0; shallow pins 0.  Next
cluster: the state let cluster (628), the if lens, or
the remaining 319 question occurrences outside state.

Selftest round 44: `TMPDIR=~/workspace/.tmp-cache/
protocol44/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol44/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run with the same TMPDIR (not a
subset): 2,331 ok, 0 FAIL, "all self-checks passed"
(+36 over round 43's 2,295: 22 surface pins + 12
census pins + 2 pin-count checks; initial runs died
on a full /tmp tmpfs before TMPDIR was set for the
run as well as the build, and the tuple-initializer
fix needed its comma at paren depth one).

## Round 45 — inherent-body let (state) cluster (2026-12-25)

Eighth bodied cluster of the round-38 body occurrence
layer: the let lens bodied whole -- its last cluster,
state, 628 of 1,738 occurrences in 157 inherent
bodies over 34 files (runtime/memories.rs 112,
runtime/threads.rs 72, runtime/projects.rs 52,
runtime/logs.rs 39, nfs_migration.rs 38, runtime.rs
37, runtime/thread_attachments.rs 36, sqlite.rs 32,
runtime/goals.rs 31, sqlite/rollout_images.rs 22,
runtime/thread_section_order.rs 20,
nfs_migration/replacement.rs 19,
runtime/queued_items.rs 18, sqlite/private.rs 13,
and twenty files with nine or fewer; busiest body
StateRuntime::init_inner, 26).  With round 43's
protocol/rollout cluster (558) and round 44's
residual cluster (552) the let lens is complete.
Every occurrence is registered verbatim as the let
text to its terminator (semicolon 572, body brace
46, chain && 10; whitespace outside string literals
collapsed, comments removed) in
`codex_inherent_body_let_state_registry.ml` (691
lines / 628 entries) with per-method agreement
against the round-38 body registry let counts for
state bodies and zero entries elsewhere; semantics
in `codex_inherent_body_let_state_surface.ml` (22
pins), counts in
`codex_inherent_body_let_state_census.ml` (12 pins).
The keyword records the binding context:
let_statement 550, if_let 51, let_else 22, let_chain
5, while_let 0.

Corpus shape, audited occurrence by occurrence:
pattern ident 537, tuple_variant 76 (Some 61, Err
12, Ok 3), tuple 9 (all arity two, channel ends and
pool pairs), struct_pattern 3, wildcard 2, path 1.
The context/pattern agreement of rounds 43 and 44
mostly holds, with one audited exception new to
this cluster: the one path pattern is a unit variant
in an if-let (let Recovery::Installed =
replacement.resume(check_access).await?,
nfs_migration.rs), binding nothing and testing the
variant alone; the two wildcards are awaited
completion signals dropped at once, no struct
pattern carries a .. rest, and 3 patterns bind a mut
inside.  Every let mut (108) and type annotation
(42, String and Option<i64>/i64 sqlx column types
leading) is on a plain statement.  Initializers:
question 254 (149 ending .await? -- the async
database cluster; 233 texts contain an await),
method_call 163, call 86 (callees led by new 36,
to_string 22, timestamp 18, rows_affected 13 over
83 distinct names), ident 41, await 21, match 20,
if 10, literal 7, reference 6, unsafe_block 4 (the
libsqlite3 FFI), struct_literal 3, operator 3,
async_block 2, block 2, field 2, closure 2, array 1
(the [0u8; 20] header buffer), macro 1 (matches!).
Continuation chain_and 10 against let_chain 5:
eight && are followed by a boolean conjunct and
three let chains follow one.  Of the 22 let-else
else blocks, 17 reach return, 2 diverge by
anyhow::bail! after a rollback, 1 breaks, 1
continues and 1 diverges by unreachable!: every one
diverges.  Semantics bodied: rounds 43/44's site
parser and evaluation model reused, with two
production deviations fixed in the state surface
without touching the earlier registries or pins -- a
bare angle comparison was not an operator, so let
deleted = ...rows_affected() > 0; classified other
(the parser knew >=, <=, == and != but left < and >
alone for fear of turbofish), now a top-level single
< or > with an operand before it is a comparison
while a ::<...> turbofish is tracked by angle depth
and an if/match initializer keeps its form; and an
else block diverging by anyhow::bail! (2 sites) was
not recognised as diverging, now bail diverges and
the divergence is named.  The round-38 let_else
secondary lens was again approximate: it registers
21 for this cluster against the exact 22 (the long
awaited query in get_phase2_input_selection), now
superseded by the exact count while the if_let,
while_let and let_mut secondary lenses agree body
for body.  ococ overlap registered only; nothing
reused.

Remaining: primary body occurrences 1,159 of 5,457
(macro 324, loop/transfer 659, effect 569, match
366, state question 642, protocol/rollout let 558,
residual let 552 and state let 628 bodied; if 840
and question 319 remain, registered by lens), a raw
occurrence sum across lenses including
already-bodied assert occurrences with no equivalent
deduction, plus the secondary overlapping lenses;
absent pub/private/variant/field-name/field-type/
derive-set/cfg-arm/serde-attribute/generator-
attribute/manual-impl/method-signature 0; shallow
pins 0.  Next cluster: the if lens (840, in parts),
or the remaining 319 question occurrences outside
state.

Selftest round 45: `TMPDIR=~/workspace/.tmp-cache/
pro45/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/pro45/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run with the same TMPDIR (not a
subset): 2,367 ok, 0 FAIL, "all self-checks passed"
(+36 over round 44's 2,331: 22 surface pins + 12
census pins + 2 pin-count checks; the first run was
lost to a runtime restart with buffered output
empty, rerun whole).

## Round 46 — inherent-body if (protocol/rollout/state) cluster (2026-12-25)

Ninth bodied cluster of the round-38 body occurrence
layer: the if lens bodied in part -- the three core
crates whole, 569 of 840 occurrences in 274 inherent
bodies over 66 files (protocol 211, rollout 127,
state 231; permissions.rs 71, recorder.rs 60,
model/thread_metadata.rs and runtime/memories.rs 38
each, models.rs 25, models/executed_tool_calls.rs
23, and sixty smaller files; busiest body
ThreadMetadata::diff_fields, 32).  Every occurrence
is registered verbatim as the if head to its
terminator (then-block brace 528, match-guard fat
arrow 33, matches! closing paren 8; whitespace
outside string literals collapsed, comments removed)
in `codex_inherent_body_if_registry.ml` (620 lines /
569 entries) with per-method agreement against the
round-38 body registry if counts for the three
crates and zero entries elsewhere; semantics in
`codex_inherent_body_if_surface.ml` (22 pins), counts
in `codex_inherent_body_if_census.ml` (12 pins).  The
keyword records the context: if 517, else_if 11,
match_guard 33, matches_guard 8 -- 41 occurrences
are pattern guards, not branch statements.

Corpus shape, audited occurrence by occurrence:
condition comparison 135 (== 60, != 50, bare angle
16, >= 7, <= 2), let 111, method_call 109 (callees
led by is_empty 28, is_some_and 14, is_some 12,
is_none 8), logic 79, negation 54 (seven
!matches!, two negated range contains), let_chain
29, path 18, call 11, field 9, macro 8 (matches! 6,
cfg! 2), question 6 (three plain ?, three .await?,
all in state); branch no_else 445, else_block 72,
else_if 11, guard_arm 33, guard_macro 8.  Two
secondary lenses close exactly: the else lens over
the cluster (161) is the 72 else blocks, the 11
else-ifs and the 78 let-else else blocks of rounds
43 and 45, nothing else; the if_let lens (130) is
the heads opening if let (111 let, 19 let_chain),
missing the 10 chains whose let follows a boolean
conjunct -- 140 heads carry a let segment in all,
one of the ten in a match guard.  Chains run to
two segments 22 times and three 7 times, carrying
one let segment 22 times and two 7 times.  36 heads
contain an await and 33 a ? inside the condition.
Semantics bodied: head parsing (condition, chain
segments, let segments wherever they sit, condition
classification with parser agreement over the whole
registry, callees and macro heads) and the
evaluation model (condition once, left to right;
let bindings live in the then branch and later
segments, not the else; && and || short-circuit; a
guard decides its arm and falls through on false,
never to an else; a question condition propagates
before any branch).  One production deviation in
this round's own parser was caught by pinning the
absent forms and fixed before registration closed:
if true classified path and if (ready) classified
call, because those branches ran first; now a
literal outranks a path and a condition whose
opening paren matches its closing one is
parenthesised, while (self.is_cancelled)() stays a
call.  No literal, parenthesised or other condition
occurs in the cluster.  ococ overlap registered
only; nothing reused.

Remaining: primary body occurrences 590 of 5,457
(macro 324, loop/transfer 659, effect 569, match
366, state question 642, let 1,738 and core if 569
bodied; if 271 and question 319 remain, registered
by lens), a raw occurrence sum across lenses
including already-bodied assert occurrences with no
equivalent deduction, plus the secondary overlapping
lenses; absent pub/private/variant/field-name/
field-type/derive-set/cfg-arm/serde-attribute/
generator-attribute/manual-impl/method-signature 0;
shallow pins 0.  Next cluster: the residual if
cluster (271) with the remaining 319 question
occurrences outside state, or either alone.

Selftest round 46: `TMPDIR=~/workspace/.tmp-cache/
pro46/run dune build -j 2 --build-dir
~/workspace/.tmp-cache/pro46/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run with the same TMPDIR (not a
subset): 2,403 ok, 0 FAIL, "all self-checks passed"
(+36 over round 45's 2,367: 22 surface pins + 12
census pins + 2 pin-count checks; the first run
caught the literal/paren ordering deviation above,
fixed and rerun whole).

## Round 47 — inherent-body if/question residual clusters (2026-12-25)

Tenth and eleventh bodied clusters of the round-38 body
occurrence layer, taken together: the last two primary
lenses bodied whole.  The residual if cluster is 271 of
840 occurrences in 128 inherent bodies over 30 files
(app-server-protocol 118, utils/path-uri 80, history 44,
prompts 13, utils/absolute-path 8, utils/json-equality
4, utils/model-facing-id 4; thread_history.rs 76,
utils/path-uri lib.rs 49; busiest body PathUri::join,
12), registered verbatim as the if head in
`codex_inherent_body_if_residual_registry.ml` (318 lines
/ 271 entries) with per-method agreement against the
round-38 body registry if counts for the residual
crates, zero in the core crates, and the round-46
registry covering the core, so the lens closes at
569 + 271 = 840; semantics in
`codex_inherent_body_if_residual_surface.ml` (22 pins),
counts in `codex_inherent_body_if_residual_census.ml`
(12 pins).  The residual question cluster is 319 of 961
occurrences in 155 bodies over 52 files (rollout 94,
utils/path-uri 62, protocol 53, prompts 33,
utils/json-equality 33, history 22,
app-server-protocol 13, utils/absolute-path 5,
utils/model-facing-id 4; recorder.rs 42; busiest body
Json::compare_fields, 15), registered verbatim as
operand plus [?] in
`codex_inherent_body_question_residual_registry.ml`
(377 lines / 319 entries) with per-method agreement for
the non-state crates and round 42's registry covering
state, so the lens closes at 642 + 319 = 961; semantics
in `codex_inherent_body_question_residual_surface.ml`
(22 pins), counts in
`codex_inherent_body_question_residual_census.ml` (12
pins).  590 occurrences bodied in the round.

If corpus: keyword if 238, else_if 14, match_guard 13,
matches_guard 6; condition let 71, logic 47 (7 heads
mixing && and ||, against the core cluster's one),
method_call 44 (is_empty 12, is_some 11, any 5),
comparison 41, path 20, let_chain 18, negation 17,
macro 7 (matches! 4, cfg! 3), field 3, call 2, deref 1;
branch no_else 194, else_block 44, else_if 14,
guard_arm 13, guard_macro 6.  The deref head
(if *network_access) is a form round 46's parser read
as other, fixed in the residual surface without
touching round 46's registry or pins.  Both secondary
lenses close exactly: else 97 over the residual crates
is the 44 else blocks, 14 else-ifs and 39 round-44
let-else blocks (whole-lens else 258, the round-38
figure), and if_let 81 is the heads opening if let,
missing the 8 chains whose let follows a conjunct of
89 let-carrying heads.  Chains run to five segments
once and four let segments once, longer than the core
cluster; no head contains an await and the 4 heads
containing a [?] carry it inside a segment, never as
the condition form.

Question corpus: family option 156, io 104, custom
Result 52, serde_json 6, macro repetition 1 -- no
anyhow outside state; operand method_call 209, call 63,
await 24 (all io), field 16, ident 2, double 2,
reference 1, match_block 1, macro_fragment 1;
continuation semicolon 171, chain 75, comma 24,
close_paren 20, close_brace 12, open_brace 10, else 2,
question 2, comparison 2, operator 1.  Field, double,
reference, match_block and macro_fragment are forms
round 42's parser read as other (21 sites), named in
the residual surface; the 2 double propagations round
42 noted sit here.  Three production deviations in
round 42's extraction are fixed here without touching
its registry or pins: its two assign continuations are
[==] comparisons (an assign continuation cannot occur,
a [?] expression is not a place), so comparison is its
own continuation; and its operand text twice swallowed
a #[cfg] attribute and once an if keyword, where here
the operand is the expression alone.  15 sites sit
inside a closure and 1 inside an async block; at 4 the
closure's Option family differs from the enclosing
method's return family, so the keyword records the
enclosing callable.  One site propagates nothing: the
macro_rules optional-repetition [?] in
ClientRequest::serialization_scope, counted by the
lens in that macro-definition body, registered as
question_macro_repetition.  Callees led by ok 27 (all
Option, converting Result so the error is discarded),
as_ref 23, map_err 21; no context wrapper outside
state.  ococ overlap registered only; nothing reused.

Remaining: primary body occurrences 0 of 5,457 (macro
324, loop/transfer 659, effect 569, match 366, question
961, let 1,738 and if 840 all bodied), a raw occurrence
sum across lenses including already-bodied assert
occurrences with no equivalent deduction, plus the
secondary overlapping lenses; absent
pub/private/variant/field-name/field-type/derive-set/
cfg-arm/serde-attribute/generator-attribute/manual-impl/
method-signature 0; shallow pins 0.  The round-38 body
occurrence layer is complete; the next layer is for the
coordinator to name (correctness re-scan, or a new
surface).

Selftest round 47: `TMPDIR=~/workspace/.tmp-cache/
proto47 dune build -j 2 --build-dir
~/workspace/.tmp-cache/proto47/build occx/lib/
protocol/codex_protocol_selfcheck.exe` clean; full
protocol selfcheck run with the same TMPDIR (not a
subset): 2,475 ok, 0 FAIL, "all self-checks passed"
(+72 over round 46's 2,403: two surfaces of 22 pins,
two censuses of 12 pins and 4 pin-count checks; the
run was CPU-starved by concurrent tracks and took
about eight minutes wall).

Round 48 (correctness negative probes + wiring
reachability; primary occurrence already 0): new
codex_constraint_negative_probes.ml, 43 adversarial
probes over constraint-shaped surface (deny-read
validator, read-deny matcher, context validation,
for_approved_command, can_write protected metadata /
prefix trick / relative escape, read matcher glob deny,
intersect_with_read_only, both WritableRoot
transcriptions, sandbox/approval override spellings,
granular flags, profile-name traversal, web-search
restriction monotonicity, review-decision / network and
exec-policy amendment / sandbox-policy wire validation)
plus a 13-entry wiring registry. First run: 11 probes
failed, all real deviations, all fixed this round:
(1) Enforcement.for_approved_command lacked the
empty-workspace-roots guard and try-materialize failure
arm (target.rs; executor-target form already had both),
so an unresolvable project-roots denial widened to root
write; (2) config-types WritableRoot::is_path_writable
ignored protected_entries and protected_metadata_names
and rejected children of root "/"; (3) approvals wire
parsing failed open: unknown network-amendment action
degraded to Rule_allow, missing host defaulted empty,
non-string exec-policy amendment elements were dropped,
Denied without rejection defaulted; (4) sandbox_policy
of_json silently downgraded invalid network_access
spelling, non-bool network_access and non-string
writable_roots. All now strict serde-form errors.
Wiring audit: can_write/intersect/codecs reached outside
protocol; validate_context_paths/deny_read_validate/
matcher reached inside protocol compositions; the
Enforcement forms of validate_managed_deny_read,
for_approved_command, get_unreadable_roots_with_context,
with_materialized_project_roots and review_decision /
network-amendment parsing had no production caller
(sandbox track consumes executor-target URI forms) --
registered and connected via managed_policy_gate /
approved_command_gate / review_decision_gate, re-exported
from Codex_binary_protocol_entry as *_gate_entry and
probe-asserted from selfcheck. Remaining primary body
occurrences 0 (unchanged); this round is correctness,
not census.

Selftest round 48: TMPDIR=~/workspace/.tmp-cache/
protocol48 dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol48/build occx/lib/
protocol/codex_protocol_selfcheck.exe clean; full
protocol selfcheck: 2,520 ok, 0 FAIL, "all self-checks
passed" (+45 over round 47: 43 probes, probe count,
binary-entry gate; first pre-fix run 2,508 ok / 11 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks, about eight minutes wall each).

Round 49 (constraint negative probes extended; primary
occurrence already 0, unchanged): 48 new adversarial
probes (91 total) over collaboration-mode Settings,
web-search tool config, externally-tagged variant keys
(ask-for-approval / review-decision second key),
approval payloads (network context, file change, parsed
command, exec-approval request, apply-patch request,
registered path) and permission-profile wire (fs entry
missing-path behavior, fs policy / managed fs / file
system permissions entries+depth+legacy roots, additional
profile, special paths), plus policy controls (deny
overrides writable/readable parent, approved-command
gate widening still cannot write a denied path, intersect
preserves deny, read-only-subpath prefix sibling). First
run: 2,526 ok / 42 FAIL (40 probes + one probe whose
assumption was wrong -- approved widening is legitimate,
the invariant is the deny survives -- + count pin), all
40 real deviations fail-open and fixed this round:
(1) collaboration mode silently cleared a wrong-typed
reasoning effort / developer instructions and defaulted
a missing model; (2) web-search config dropped
non-string allowed domains and wrong-typed location;
(3) externally-tagged enums accepted a second variant
key; (4) approval codecs raised exceptions instead of
Error (network context host, file-change content) or
dropped invalid nested constraint objects -- notably an
unknown exec-approval kind degraded to command, so a
near-miss human_command lost its fresh-human-decision
requirement, and invalid amendments/decisions/additional
permissions vanished; (5) permission wire silently
ignored unknown missing_path_behavior, non-array entries,
negative/string glob depth, non-string legacy roots and
wrong-typed additional-profile fields. All now strict
serde-form errors; valid-shape controls pass. ococ
overlap registered only; nothing reused.

Selftest round 49: TMPDIR=~/workspace/.tmp-cache/
protocol49 dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol49/build occx/lib/
protocol/codex_protocol_selfcheck.exe clean; full
protocol selfcheck: 2,568 ok, 0 FAIL, "all self-checks
passed" (+48 over round 48's 2,520; intermediate runs
2,566 ok / 2 FAIL and 2,567 ok / 1 FAIL were a probe
using "ultra" -- a valid open-string reasoning effort --
and the probe-count pin, both corrected; runs
CPU-starved by concurrent tracks, about eight minutes
wall each, one run lost to a runtime restart and rerun).
Remaining primary body occurrences 0 (unchanged).

Round 50 (constraint negative probes extended with
parameter-differential matrices; primary occurrence
already 0, unchanged): 41 new adversarial probes (132
total). Differential matrices: web-search restrict_to
over the full 4x4 mode matrix (= lattice minimum),
sandbox-policy full-network/full-disk-write over variant
x network parameter, granular one-hot flags (no flag
implies another), access-mode precedence + legacy none
alias, can_write access-by-location. Strictness over the
remaining constraint wire: sandbox-policy workspace-write
exclude flags / writable_roots / type tag, external bool
network_access, granular defaulted-flag types, collaboration
mode/mode/model/effort parameters, closed-enum near-misses
(summary/verbosity/personality/web-search/reviewer/network/
context-size/mode-kind, guardian_subagent alias control),
profile-name dot/space/non-ASCII, permission-profile tagged
+ legacy arms, managed fs, active permission profile, fs
entry/path/policy parameters, review-decision variant
payloads, network amendment/context, file-change delete,
parsed-command search. First run: 2,599 ok / 10 FAIL
(9 probes + count pin), all 9 real deviations fixed this
round, verified against upstream models.rs: (1) tagged
PermissionProfile Managed/External defaulted a missing or
wrong-typed network to restricted (network is required,
no serde default); (2) legacy untagged arm silently
defaulted non-object network, non-bool enabled and
non-object file_system to an empty restricted profile;
(3) ManagedFileSystemPermissions::Restricted accepted
missing entries (required Vec upstream); (4)
ActivePermissionProfile raised an exception on missing/
wrong-typed id and silently cleared a wrong-typed extends.
All now strict serde-form errors; valid-shape controls
pass. ococ overlap registered only; nothing reused.

Selftest round 50: TMPDIR=~/workspace/.tmp-cache/
proto50 dune build -j 2 --build-dir
~/workspace/.tmp-cache/proto50/build occx/lib/
protocol/codex_protocol_selfcheck.exe clean; full
protocol selfcheck: 2,609 ok, 0 FAIL, "all self-checks
passed" (+41 over round 49's 2,568; first pre-fix run
2,599 ok / 10 FAIL, exactly the deviations above; runs
CPU-starved by concurrent tracks, about eight minutes
wall each). Remaining primary body occurrences 0
(unchanged).

Round 51 (constraint negative probes extended to the
models / response-item / user-input wire; primary
occurrence already 0, unchanged): 35 new adversarial
probes (167 total) over ContentItem detail/annotations/
logprobs, agent/reasoning text, LocalShellAction command/
timeout_ms/env/working_directory/user, WebSearchAction
query/queries/url/pattern (unknown tag stays Other,
serde(other) control), BaseInstructions provenance,
every ResponseItem variant's required Vec/String fields
and wrong-typed Option fields (message phase, reasoning
summary/content, encrypted_function_args, tool-search
arguments, function/custom output, web-search action,
compaction, configuration-update empty effort,
passthrough turn_id/create_time which carry no
DefaultOnError upstream), UserInput text_elements/
TextElement byte_range/placeholder and detail, and FCO
detail. First run: 2,611 ok / 33 FAIL (the 2 controls
passed), all 33 real deviations in codex_models.ml,
verified against upstream models.rs / user_input.rs:
required fields defaulted to empty/Null or raised
exceptions instead of Error, wrong-typed Option fields
silently cleared to None, non-string list elements and
env values dropped, near-miss detail/phase/provenance
spellings cleared, negative/fractional timeout_ms and
byte ranges accepted or zeroed, malformed passthrough
and web-search action dropped. All now strict
serde-form errors via shared req/opt result helpers in
codex_models.ml; passthrough_of_json and
text_element_of_json keep legacy degrading wrappers for
event callers, with strict *_result forms used by
response_item_of_json / user_input_of_json. ococ
overlap registered only; nothing reused.

Selftest round 51: TMPDIR=~/workspace/.tmp-cache/
proto51 dune build -j 2 --build-dir
~/workspace/.tmp-cache/proto51/build occx/lib/
protocol/codex_protocol_selfcheck.exe clean; full
protocol selfcheck: 2,644 ok, 0 FAIL, "all self-checks
passed" (+35 over round 50's 2,609; first pre-fix run
2,611 ok / 33 FAIL, exactly the deviations above; runs
CPU-starved by concurrent tracks). Remaining primary
body occurrences 0 (unchanged).

Round 52 (constraint negative probes extended to the hook /
agent-status event wire + wiring registry; primary
occurrence already 0, unchanged): 26 new adversarial probes
(193 total). Hook main path (hook_started via event_msg)
and sub path (hook_completed via event_msg, plus direct
hook_run_summary_of_json and the new hook_run_gate,
re-exported from the binary protocol entry) each triggered
valid and adversarial; wiring registry extended 13 -> 17
(event_msg_of_json / hook_run_summary_of_json /
agent_status_of_json reached inside protocol, hook_run_gate
gate-connected), every registered point has a caller.
First build failed only on the agent_statuses_of_json
signature probe (total list vs result), itself one of the
deviations. Deviations fixed this round, verified against
upstream protocol.rs: (1) HookRunSummary defaulted every
field -- near-miss blocked status degraded to running,
stop/feedback entry kinds to context, async/scope typos to
sync/thread, missing required fields and wrong-typed
Option fields silently cleared; now strict serde form
(only source defaults to Unknown, builtin stays skip).
(2) hook_started/hook_completed event arms used typed_or
with a fabricated default run and cleared wrong-typed
turn_id; now strict result forms, malformed run is an
event_msg Error. (3) AgentStatus completed accepted a
non-string payload as None. (4) CollabAgentRef /
CollabAgentStatusEntry defaulted missing thread_id,
cleared wrong-typed nickname/role and accepted both
agent_role and its alias agent_type. (5) agent_statuses
map silently dropped invalid values and non-objects;
now a result. (6) collab spawn/interaction/close/resume
end events degraded unknown/missing status to pending_init,
waiting begin/end dropped invalid receiver agents /
status entries; now strict result forms in event_msg, and
the collab tool-call item propagates receiver_agents /
agents_states errors. Valid-shape controls pass (blocked
status and stop entry preserved, source-absent default,
alias-only role, builtin ignored). ococ overlap registered
only; nothing reused.

Selftest round 52: TMPDIR=~/workspace/.tmp-cache/
protocol52 dune build -j 2 --build-dir
~/workspace/.tmp-cache/protocol52/build occx/lib/
protocol/codex_protocol_selfcheck.exe; full protocol
selfcheck run with TMPDIR under protocol52 (an earlier run
without it died on the 512M /tmp tmpfs in generate-export
checks, unrelated): 2,669 ok / 1 FAIL (probe-count pin
only, 197 vs actual 193); corrected rerun: 2,670 ok,
0 FAIL, all self-checks passed (+26 over round 51). Remaining primary body occurrences 0 (unchanged).

Round 53 (constraint negative probes extended to the
approval-shaped event wire; primary occurrence already 0,
unchanged): 21 new adversarial probes in the new sibling
file codex_approval_event_negative_probes.ml (the round
48-52 probe file is at the 2000-line cap), over
request_permissions / request_user_input /
elicitation_request+abandoned / guardian_assessment /
patch_apply_begin+updated+end, each triggered valid and
adversarial through event_msg_of_json (main path) plus the
approval_event_gate sub-path re-exported from the binary
protocol entry; wiring registry 9 points, every registered
point has a caller. First run: 2,677 ok / 15 FAIL (the 6
controls passed), all 15 real deviations, verified against
upstream approvals.rs / request_permissions.rs /
request_user_input.rs / protocol.rs: (1) request_permissions
typed_or-defaulted a malformed permission profile to an
empty request and fabricated call_id/started_at_ms/reason,
accepted both environmentId spellings; (2) guardian
near-miss denied degraded to in_progress, near-miss
risk/authorization/decision_source cleared to None, and a
malformed action became a fabricated shell command (source
near-miss to shell, network protocol to https); (3) patch
near-miss failed degraded to completed, success/auto_approved
wrong types to false, malformed changes dropped from the
map; (4) elicitation malformed request became a fabricated
empty form, id/server fabricated; (5) user-input questions/
isBlocking fabricated, malformed question elements dropped,
negative autoResolutionMs accepted. All now strict
serde-form errors via *_of_json_result forms in
codex_protocol_types.ml + codex_event_payloads.ml
(file_changes / question / elicitation / guardian action),
wired into the eight event_msg arms; total decoders kept
for other callers. Controls pin upstream defaults:
guardian turn_id/started_at_ms default, review_reason
serde(other) Unknown, patch-end changes default, question
options/autoResolutionMs required-but-nullable. ococ
overlap registered only; nothing reused.

Selftest round 53: TMPDIR=~/workspace/.tmp-cache/proto53
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto53/build occx/lib/protocol/codex_protocol_selfcheck.exe;
full protocol selfcheck: 2,692 ok, 0 FAIL, "all self-checks
passed" (+22 over round 52's 2,670: 21 probes + count pin;
first pre-fix run 2,677 ok / 15 FAIL, exactly the deviations
above; runs CPU-starved by concurrent tracks). Remaining
primary body occurrences 0 (unchanged).

Round 54 continued (tool-call lifecycle event negative
probes; the sandbox-policy half of round 54 landed as
1a1a51bf): 34 new adversarial probes in the new sibling
file codex_tool_call_event_negative_probes.ml over
mcp_startup_update/complete, mcp_tool_call_begin/
progress/end, web_search_begin/end,
image_generation_begin/end, exec_command_begin/
output_delta/end, terminal_interaction,
view_image_tool_call and dynamic_tool_call_response,
each triggered valid and adversarial through
event_msg_of_json (main path, reached from rollout
replay) plus the tool_call_event_gate sub-path
re-exported from the binary protocol entry; wiring
registry 16 points, every registered point has a
caller. First run: 2,729 ok / 32 FAIL (31 probes + the
binary-entry gate; the 3 controls passed), all real
deviations verified against upstream protocol.rs /
mcp.rs / items.rs / dynamic_tools.rs / ext-items
image_generation.rs: (1) exec near-miss declined/
failure degraded to completed, missing exit_code to
0, malformed parsed_cmd elements and non-string
command elements dropped/blanked, source near-miss to
agent, output-delta stream near-miss to stdout and
invalid base64 chunk to empty; (2) mcp startup
near-miss state to starting, failed without error and
reason near-miss accepted, malformed startup-complete
elements dropped, invocation identity/arguments
fabricated, read_only_hint wrong type to Some false,
app-ui display-mode near-miss to inline, result
malformed to fabricated Err, duration malformed to
zero, and CallToolResult isError (camelCase upstream)
unread so an error result read as success; (3) web
search / image generation identity, query, action,
status, image ref, failure, saved_path (relative
accepted), revised_prompt and input-image elements
fabricated or dropped; (4) dynamic response success,
content elements, error and arguments fabricated or
dropped; (5) duplicate known fields let the first
spelling win. All now strict serde-form errors via
*_of_json_result forms in codex_protocol_types.ml +
codex_event_payloads.ml (duration, invocation, app
ui, call-tool result, startup status/failure, image
ref/failure/input, dynamic content item), wired into
the fifteen event_msg arms; total decoders kept for
other callers, call_tool_result total decoder now
reads camelCase structuredContent/isError/_meta with
snake fallback. Controls pin upstream defaults: mcp
turn_id, exec source/started_at_ms/aggregated_output,
web-search serde(other) action, image_metadata
DefaultOnError, required-but-nullable arguments/
error/revised_prompt. Registered divergences, not
probed: exec cwd / view-image path are PathUri
upstream but plain strings in internal fixtures
(type-strict only); CallToolResult dual spellings
both validated, dual presence is an error. ococ
overlap registered only; nothing reused.

Selftest round 54 continued: TMPDIR=~/workspace/
.tmp-cache/proto54b dune build -j 2 --build-dir
~/workspace/.tmp-cache/proto54b/build occx/lib/
protocol/codex_protocol_selfcheck.exe; full protocol
selfcheck: 2,761 ok, 0 FAIL, "all self-checks
passed" (+36 over the 2,725 pre-round total: 34
probes + count pin + binary-entry gate; first pre-fix
run 2,729 ok / 32 FAIL, exactly the deviations
above; runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 55 (turn lifecycle event negative probes; primary
occurrence already 0, unchanged): 30 new adversarial
probes in the new sibling file
codex_turn_lifecycle_event_negative_probes.ml over error /
warning / guardian_warning / thread_rolled_back /
turn_started / turn_complete / turn_aborted / token_count,
each triggered valid and adversarial through
event_msg_of_json (main path) plus the
turn_lifecycle_event_gate sub-path re-exported from the
binary protocol entry; wiring registry 8 points, every
registered point has a caller. First run: 2,763 ok / 30
FAIL (29 probes + the binary-entry gate; the defaults
control passed), all real deviations verified against
upstream protocol.rs / turn_input.rs / agent_path.rs /
account.rs: (1) error/warning/guardian message fabricated
empty, malformed codex_error_info cleared to None;
(2) thread_rolled_back num_turns fabricated 0, negative
and >u32 accepted; (3) turn_started turn_id fabricated,
collaboration_mode_kind near-miss degraded to default,
attribution identity fabricated, initiating_agent_path
unvalidated; (4) turn_complete/aborted identity and
nested error fabricated, abort reason near-miss degraded
to interrupted; (5) token_count info/rate_limits wrong
types cleared, token usage counts fabricated zero,
rate-limit window percent / credits booleans / spend
control fabricated, rate_limit_reached_type near-miss
cleared, duplicate known fields let the first spelling
win. All now strict serde-form errors via *_of_json_result
forms in codex_protocol_types.ml (error, warning,
thread_rolled_back, turn_attribution, turn_started,
turn_complete, turn_aborted, token_usage,
token_usage_info, rate_limit_window, credits,
spend_control, rate_limit_snapshot, token_count), wired
into the eight event_msg arms; total decoders kept for
other callers. Controls pin upstream defaults:
codex_error_info and plan_type serde(other),
collaboration_mode_kind default + aliases,
cache_write_input_tokens default. Correction during the
round: plain Option fields are missing-as-None upstream
(protocol.rs turn_complete / turn_aborted deserializes-
without tests), so only wrong types are errors; an
initial required-but-nullable reading overshot and broke
five upstream-derived fixtures, now fixed. Registered
for a later round, not changed here: rounds 53-54 pin
some Option fields as required-but-nullable
(question options/autoResolutionMs, dynamic response
error/arguments), which the same serde rule suggests is
overshoot. ococ overlap registered only; nothing reused.

Selftest round 55: TMPDIR=~/workspace/.tmp-cache/proto55
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto55/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,793 ok, 0 FAIL, "all self-checks passed" (+32 over the
2,761 pre-round total: 30 probes + count pin +
binary-entry gate; first pre-fix run 2,763 ok / 30 FAIL,
exactly the deviations above; one interim run without
TMPDIR died on the 512M /tmp tmpfs in generate-export
checks, unrelated). Remaining primary body occurrences
0 (unchanged).

Round 56 (message / reasoning / delta / plan event
negative probes; primary occurrence already 0,
unchanged): 31 new adversarial probes in the new sibling
file codex_message_event_negative_probes.ml over
agent_message / user_message / agent_reasoning /
agent_reasoning_raw_content /
agent_reasoning_section_break /
agent_message_content_delta / plan_delta /
reasoning_content_delta / reasoning_raw_content_delta /
plan_update, each triggered valid and adversarial through
event_msg_of_json (main path) plus the message_event_gate
sub-path re-exported from the binary protocol entry;
wiring registry 11 points, every registered point has a
caller. First run: 2,796 ok / 30 FAIL (29 probes + the
binary-entry gate; the 2 controls passed), all real
deviations verified against upstream protocol.rs /
items.rs (+ display.rs StoredModeration) /
memory_citation.rs / models.rs / user_input.rs /
plan_tool.rs: (1) agent message fabricated empty, phase
and delivery near-misses cleared, malformed questions /
file_environment / memory_citation / moderation dropped
or fabricated (item_id, environmentId, citation path,
lineStart/lineEnd outside u32); (2) user message
fabricated empty, client_id wrong type cleared, optional
string-list, detail, order, local-media, audio-reference
and text-element elements dropped, cleared or zeroed;
(3) reasoning text fabricated empty, section-break
defaults accepted wrong types; (4) delta identity/delta
fabricated empty, summary/content index defaults accepted
wrong types; (5) plan_update accepted missing plan,
step-status near-miss degraded to pending, missing step
fabricated, and unknown fields despite
deny_unknown_fields (also on PlanItemArg and
AsyncUserInputQuestion); (6) duplicate known fields let
the first spelling win. All now strict serde-form errors
via *_of_json_result forms in codex_protocol_types.ml
(agent_message, user_message, agent_reasoning,
agent_reasoning_raw_content,
agent_reasoning_section_break, the four deltas,
plan_update, plus nested moderation / question /
file_environment / memory_citation / audio_reference /
plan_item validators), wired into the ten event_msg
arms; total decoders kept for other callers (agent/user
total forms extracted verbatim from the arms). Controls
pin upstream defaults: Option fields missing-as-None,
serde(default) lists and indices, section-break
defaults, moderation display / promptWellbeingResults as
opaque fail-closed Values, delta content_format
serde(skip), unknown extra fields ignored where upstream
has no deny_unknown_fields. Registered divergence, not
probed: MessagePhase skill / mention struct variants are
valid upstream but the occx phase type carries only the
three unit variants. ococ overlap registered only;
nothing reused.

Selftest round 56: TMPDIR=~/workspace/.tmp-cache/proto56
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto56/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,826 ok, 0 FAIL, "all self-checks passed" (+33 over the
2,793 pre-round total: 31 probes + count pin +
binary-entry gate; first pre-fix run 2,796 ok / 30 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks, one postfix run lost to a runtime
restart and rerun clean). Remaining primary body
occurrences 0 (unchanged).

Round 57 (item / hook event negative probes; primary
occurrence already 0, unchanged): 25 new adversarial
probes in the new sibling file
codex_item_hook_event_negative_probes.ml over
item_started / item_completed / hook_started /
hook_completed with the nested TurnItem and HookRunSummary
payloads, each triggered valid and adversarial through
event_msg_of_json (main path) plus the item_hook_event_gate
sub-path re-exported from the binary protocol entry;
wiring registry 7 points, every registered point has a
caller. First run: 2,831 ok / 22 FAIL (21 probes + the
binary-entry gate; the 4 controls passed), all real
deviations verified against upstream protocol.rs /
items.rs: (1) item thread/turn identity fabricated empty,
missing/unknown nested item degraded to a fabricated
ContextCompaction, completed_at_ms wrong type zeroed,
content_token_count negative (u64 upstream) accepted;
(2) lenient TurnItem arms fabricated or dropped fields
(Plan, Reasoning, ContextCompaction, ImageView,
ImageGeneration, Entered/ExitedReviewMode, FileChange,
McpToolCall identity, changes/status, server/tool/
arguments/status/error); (3) hook Option overshoot from
rounds 52-54, registered in round 55: turn_id and run
status_message / completed_at / duration_ms were
required-but-nullable where serde Option is
missing-as-None; (4) duplicate known fields let the first
spelling win on item/hook events, the hook run/entry and
nested items. All now strict serde-form errors via
item_started/item_completed *_of_json_result forms in
codex_protocol_types.ml, strict lenient-arm validators in
codex_items.ml (turn_item_of_json has no caller outside
protocol_types), and duplicate/Option fixes in
codex_event_payloads.ml hook_run_summary; the three
round-52 constraint probes pinning the overshoot were
corrected in place (count unchanged). Controls pin
upstream defaults: Option missing-as-None,
completed_at_ms serde default 0, content_token_count /
started_at_ms serde default, Reasoning raw_content
default, hook source default Unknown, builtin
serde(skip), unknown extra fields ignored. Registered
divergence, not probed: thread_id is a UUID upstream but
the occx wire carries a plain string and established
fixtures use non-UUID ids. ococ overlap registered only;
nothing reused.

Selftest round 57: TMPDIR=~/workspace/.tmp-cache/proto57
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto57/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,853 ok, 0 FAIL, "all self-checks passed" (+27 over the
2,826 pre-round total: 25 probes + count pin +
binary-entry gate; first pre-fix run 2,831 ok / 22 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks). Remaining primary body occurrences
0 (unchanged).

Round 58 (realtime / auth / model auxiliary event negative
probes; primary occurrence already 0, unchanged): 26 new
adversarial probes in the new sibling file
codex_realtime_model_event_negative_probes.ml over
auth_recovery_started / auth_recovery_completed /
realtime_conversation_started /
realtime_conversation_realtime /
realtime_conversation_closed / realtime_conversation_sdp /
realtime_conversation_list_voices_response / model_reroute /
model_verification / turn_moderation_metadata /
safety_buffering, each triggered valid and adversarial
through event_msg_of_json (main path) plus the
realtime_model_event_gate sub-path re-exported from the
binary protocol entry; wiring registry 14 points, every
registered point has a caller. First run: 2,856 ok / 25
FAIL (24 probes + the binary-entry gate; the 2 controls
passed), all real deviations verified against upstream
protocol.rs / realtime.rs: (1) auth provider/message, sdp,
reroute models and safety model fabricated empty, Option
fields (realtime_session_id, closed reason, faster_model)
cleared on wrong type; (2) started version defaulted to v2
on missing/near-miss, reroute reason defaulted, verification
elements dropped; (3) missing/malformed realtime payload
degraded to a fabricated Error event, nested RealtimeEvent
arms fabricated identity/text, audio-frame u32/u16 bounds
unchecked, handoff/noop/response/history-item fields
fabricated or near-miss enums degraded (role, outcome);
(4) missing voices degraded to the builtin list, voice
elements dropped, voice defaults defaulted; (5) moderation
metadata fabricated null, safety lists zeroed and ui flag
defaulted false; (6) duplicate known fields let the first
spelling win. All now strict serde-form errors via
*_of_json_result forms in codex_protocol_types.ml wired
into the eleven event_msg arms, plus strict
realtime_event_of_json / realtime_voices_list_of_json /
realtime_item_of_json / realtime_audio_frame_of_json /
bem_item_presentation_of_json in codex_event_payloads.ml
(no caller outside protocol for the first two; valid
fixtures unchanged). Controls pin upstream defaults:
Option fields missing-as-None, voices v3 serde default,
moderation metadata and ConversationItemAdded as opaque
Values (null is a real metadata value), unknown extra
fields ignored. ococ overlap registered only; nothing
reused.

Selftest round 58: TMPDIR=~/workspace/.tmp-cache/proto58
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto58/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,881 ok, 0 FAIL, "all self-checks passed" (+28 over the
2,853 pre-round total: 26 probes + count pin +
binary-entry gate; first pre-fix run 2,856 ok / 25 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks, and one run lost to a full /tmp tmpfs
before TMPDIR was set on the exe as well). Remaining
primary body occurrences 0 (unchanged).

Round 59 (thread-state / notice / review event negative
probes; primary occurrence already 0, unchanged): 24 new
adversarial probes in the new sibling file
codex_thread_state_event_negative_probes.ml over
thread_settings_applied / environment_connected /
environment_disconnected / thread_goal_updated /
thread_queue_changed / deprecation_notice / stream_error /
turn_diff / entered_review_mode / exited_review_mode with
the nested ThreadSettingsSnapshot, ThreadGoal, ReviewTarget
and ReviewOutputEvent payloads, each triggered valid and
adversarial through event_msg_of_json (main path) plus the
thread_state_event_gate sub-path re-exported from the
binary protocol entry; wiring registry 14 points, every
registered point has a caller. Deviations verified against
upstream protocol.rs, all real: (1) missing snapshot / goal
/ review target fabricated (empty snapshot, active goal,
uncommitted-changes target), environment / queue / diff /
summary / message identity fabricated empty, snake_case
thread_id accepted where the wire is camelCase threadId;
(2) snapshot approval policy / reviewer near-miss
defaulted, malformed permission_profile degraded to
disabled, collaboration mode fabricated, Option fields
cleared on wrong type or near-miss enum, list elements
dropped, spawn override / guardian retention (usize)
unchecked; (3) goal status near-miss defaulted to active,
nested counters zeroed; (4) stream codex_error_info
malformed struct variant cleared to None; (5) review
finding fields fabricated, priority / line-range i32 / u32
bounds unchecked; (6) duplicate known fields let the first
spelling win. All now strict serde-form errors via
*_of_json_result forms in codex_protocol_types.ml wired
into the ten event_msg arms, plus strict
thread_settings_snapshot_of_json / thread_goal_of_json /
review_target_of_json / review_output_event_of_json /
review_finding_of_json in codex_event_payloads.ml (no
caller outside protocol for snapshot / goal; review
callers already handle Error; valid fixtures unchanged).
Controls pin upstream defaults: Option fields
missing-as-None, disabled_plugin_ids and tokenBudget serde
defaults, codex_error_info unknown future tag as Other,
unknown extra fields ignored. Registered divergence, not
probed: thread_id is a UUID upstream and snapshot cwd an
AbsolutePathBuf, but the occx wire carries plain strings
and established fixtures use non-UUID ids. ococ overlap
registered only; nothing reused.

Selftest round 59: TMPDIR=~/workspace/.tmp-cache/proto59
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto59/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,907 ok, 0 FAIL, "all self-checks passed" (+26 over the
2,881 pre-round total: 24 probes + count pin +
binary-entry gate; the pre-fix run and one postfix run
were lost to a full /tmp tmpfs and a runtime restart,
rerun clean). Remaining primary body occurrences 0
(unchanged).

Round 60 (session / dynamic-request / raw-response /
private-session / collab-begin / sub-agent-activity event
negative probes; primary occurrence already 0, unchanged):
25 new adversarial probes in the new sibling file
codex_session_collab_event_negative_probes.ml over
session_configured / dynamic_tool_call_request /
raw_response_item / raw_response_completed /
private_session_event / collab_agent_spawn_begin /
collab_agent_interaction_begin / collab_close_begin /
collab_resume_begin / sub_agent_activity, each triggered
valid and adversarial through event_msg_of_json (main path)
plus the session_collab_event_gate sub-path re-exported
from the binary protocol entry; wiring registry 15 points,
every registered point has a caller. First run: 2,910 ok /
24 FAIL (23 probes + the binary-entry gate; the 2 controls
passed), all real deviations verified against upstream
protocol.rs / dynamic_tools.rs / response_usage.rs /
agent_path.rs: (1) session identity / model / cwd
fabricated empty, approval policy near-miss defaulted to
on-request, malformed permission_profile and legacy
sandbox_policy degraded to disabled (a privilege widening)
and a missing profile pair fabricated disabled, Option
fields cleared on wrong type, reviewer near-miss
defaulted, active profile / network proxy nested fields
fabricated; (2) dynamic request identity fabricated empty,
snake_case call_id accepted where the wire is camelCase
callId, missing arguments fabricated null; (3) missing /
malformed raw item degraded to Other, raw-completed
identity fabricated, token usage / guardian / usage
metadata nested fields zeroed or cleared; (4) private
session payload fabricated an interrupted TurnAborted
(occx externally tagged convention; no upstream serde
form); (5) collab-begin identity / prompt / model
fabricated, spawn reasoning effort defaulted to medium,
resume Option fields cleared; (6) sub-agent kind near-miss
defaulted to started and agent_path unvalidated; (7)
duplicate known fields let the first spelling win. All now
strict serde-form errors via *_of_json_result forms in
codex_protocol_types.ml wired into the ten event_msg arms,
plus strict session_network_proxy_runtime_of_json /
guardian_response_attribution_of_json /
response_usage_metadata_of_json and
agent_path_of_string_result in codex_event_payloads.ml
(valid fixtures unchanged). Controls pin upstream
defaults: thread_id falls back to session_id,
approvals_reviewer / started_at_ms / occurred_at_ms serde
defaults, legacy sandbox_policy projection when
permission_profile is absent or null, thread_source
arbitrary Feature string, Option fields missing-as-None,
ResponseItem unknown future tag as Other, unit events
context_compacted / shutdown_complete, unknown extra
fields ignored. Registered divergence, not probed:
session/thread ids are UUIDs and cwd an AbsolutePathBuf
upstream, but the occx wire carries plain strings and
established fixtures use non-UUID ids. ococ overlap
registered only; nothing reused.

Selftest round 60: TMPDIR=~/workspace/.tmp-cache/proto60
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto60/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,934 ok, 0 FAIL, "all self-checks passed" (+27 over the
2,907 pre-round total: 25 probes + count pin +
binary-entry gate; first pre-fix run 2,910 ok / 24 FAIL,
exactly the deviations above). Remaining primary body
occurrences 0 (unchanged).

Round 61 (collab end / waiting event negative probes;
primary occurrence already 0, unchanged): 24 new
adversarial probes in the new sibling file
codex_collab_end_event_negative_probes.ml over
collab_agent_spawn_end / collab_agent_interaction_end /
collab_waiting_begin / collab_waiting_end /
collab_close_end / collab_resume_end with the nested
CollabAgentRef, CollabAgentStatusEntry and AgentStatus
payloads, each triggered valid and adversarial through
event_msg_of_json (main path) plus the
collab_end_event_gate sub-path re-exported from the
binary protocol entry; wiring registry 11 points, every
registered point has a caller. This closes the last
event_msg arms not covered by rounds 53-60 (the
serde(skip) network_approval_resolved /
permission_reply_error variants have no upstream wire
form and stay Raw_event). First run: 2,943 ok / 17 FAIL
(17 probes; the 7 controls / already-strict probes,
count pin and binary-entry gate already passing via the
round-52 status check),
all real deviations verified against upstream
protocol.rs: (1) call / sender / receiver identity,
prompt and model fabricated empty on all six arms;
(2) spawn reasoning_effort defaulted to medium on
missing / wrong type; (3) Option nickname / role /
new_thread_id fabricated as Some "" on wrong type, and
new_thread_id absence accepted although it is a required
Option upstream (no serde default); (4)
receiver_thread_ids missing degraded to [] and wrong-type
elements fabricated empty; (5) nested agent ref / status
entry duplicate known fields let the first spelling win;
(6) duplicate known fields let the first spelling win.
All now strict serde-form errors via the rewritten
*_of_json_result forms in codex_protocol_types.ml
(superseding the round-52 status-only checks; the now
unused strict_list_field_r helper removed), plus
duplicate-field checks in collab_agent_ref_of_json /
collab_agent_status_entry_of_json in
codex_event_payloads.ml (valid fixtures unchanged).
Controls pin upstream defaults: started_at_ms /
completed_at_ms serde defaults, nickname / role Option
missing-as-None, new_thread_id null as None,
receiver_agents / agent_statuses Vec defaults,
agent_type alias alone, AgentStatus completed null
payload, unknown extra fields ignored. Registered
divergence, not probed: thread ids are UUIDs upstream,
but the occx wire carries plain strings and established
fixtures use non-UUID ids. ococ overlap registered only;
nothing reused.

Selftest round 61: TMPDIR=~/workspace/.tmp-cache/proto61
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto61/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,960 ok, 0 FAIL, "all self-checks passed" (+26 over the
2,934 pre-round total: 24 probes + count pin +
binary-entry gate; first pre-fix run 2,943 ok / 17 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks). Remaining primary body occurrences
0 (unchanged).

Round 62 (rollout item negative probes; primary occurrence
already 0, unchanged): 29 new adversarial probes in the new
sibling file codex_rollout_item_negative_probes.ml over the
rollout envelope above the event_msg arms closed in round
61 (RolloutItemWire tag/payload, dynamic_tools_updated,
inter_agent_communication(_metadata), compacted,
token_usage_record, world_state, security_risk_score,
retained_context, realtime_item, response_item metadata,
event_msg rejected_audio_file_ids, RolloutLine envelope),
each triggered valid and adversarial through
rollout_item_of_json / decode_rollout_line (main path,
rollout replay) plus the rollout_item_gate sub-path
re-exported from the binary protocol entry; wiring registry
12 points, every registered point has a caller. First run:
2,964 ok / 27 FAIL (26 probes + the binary-entry gate; the
3 controls / already-strict probes and count pin passed),
all real deviations verified against upstream
rollout_payload.rs / history lib.rs / protocol.rs /
dynamic_tools.rs / security_risk.rs / retained_context.rs /
realtime.rs: (1) a known tag without payload, or with a
non-object payload, degraded to the forward-compat unknown
item; (2) dynamic thread identity fabricated empty and
malformed tool specs silently dropped, spec name /
description / inputSchema fabricated, snake_case
input_schema accepted where the wire is camelCase;
(3) inter-agent trigger_turn defaulted false, author /
recipient / content fabricated (missing identity raised
Parse_error instead of returning Error), agent paths
unvalidated, Option / passthrough fields cleared;
(4) compacted message fabricated empty, replacement
history / metadata cleared on wrong type, window_number /
window ids / compaction_response_id cleared, malformed
latest_token_usage_record dropped to None, checkpoint
payloads raw-accepted, legacy numeric window_id cleared
instead of filling window_number; (5) world_state full /
state defaulted; (6) token-usage record identity raised
instead of Error and the usage trio zeroed; (7) security /
retained / realtime raw payloads accepted any shape;
(8) response-item metadata raw-accepted, rejected audio
ids dropped non-string elements; (9) duplicate known
fields let the first spelling win, including the line
timestamp / ordinal. All now strict serde-form errors via
the rewritten rollout_item_of_json / compacted_item_of_json
/ decode_rollout_line in codex_rollout.ml plus
dynamic_tool_spec_of_json_result /
inter_agent_communication_of_json_result /
token_usage_record_of_json_result /
world_state_item_of_json_result in codex_protocol_types.ml,
also wired into the typed layer arms in
codex_rollout_typed_payloads.ml (valid fixtures unchanged).
Controls pin upstream defaults: compacted Option fields
absent-or-null and the legacy numeric window_id,
dynamic empty catalog, token-usage model default,
security optional fields, response-item metadata
absent-or-null, line ordinal absent-or-null, unknown extra
fields ignored. Registered divergences, not probed: a
truly unknown future tag stays Item_unknown in the rollout
reader (the strict typed layer rejects it), session_meta /
turn_context payload interiors keep their established
minimal-fixture leniency (only the envelope object shape
probed), thread ids are UUIDs upstream but the occx wire
carries plain strings, the line images envelope stays
raw-preserved, and checkpoint / retained flattened
interiors validate shape on the main path with deep typing
in the typed layer. ococ overlap registered only; nothing
reused.

Selftest round 62: TMPDIR=~/workspace/.tmp-cache/proto62
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
proto62/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
2,991 ok, 0 FAIL, "all self-checks passed" (+31 over the
2,960 pre-round total: 29 probes + count pin +
binary-entry gate; first pre-fix run 2,964 ok / 27 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks). Remaining primary body occurrences
0 (unchanged).

Round 63 (response item negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_response_item_negative_probes.ml over the
ResponseItem interior below the rollout envelope closed in
round 62 (all 17 arms, ContentItem / AgentMessageInputContent
/ ReasoningItem* / LocalShellAction / WebSearchAction /
FunctionCallOutputContentItem nesting,
InternalChatMessageMetadataPassthrough + item_metadata
provenance, ConfigurationReasoning), each triggered valid and
adversarial through response_item_of_json (main path, rollout
replay / history projection) plus the response_item_gate
sub-path re-exported from the binary protocol entry; wiring
registry 13 points, every registered point has a caller.
First run: 2,999 ok / 20 FAIL (19 probes + the binary-entry
gate; the 7 controls / already-strict probes and count pin
passed), all real deviations verified against upstream
models.rs / models/item_metadata.rs /
models/configuration_update.rs: (1) required Option fields
without a serde default fabricated as None when absent
(reasoning encrypted_content, local_shell_call /
tool_search_call / tool_search_output call_id, and
LocalShellExecAction timeout_ms / working_directory / env /
user); (2) duplicate known fields let the first spelling win
on every arm and in nested content / agent / reasoning /
function-output content, shell and web actions, passthrough
strict fields and configuration reasoning; (3) malformed
content_item_metadata was retained as fabricated Unknown
attribution instead of degrading to None under DefaultOnError
(unknown provenance tag, missing required
from_additional_requirements, wrong-typed hook / namespace /
legacy fallback fields, non-object element); (4) a malformed
passthrough on arms that do not carry it (additional_tools,
configuration_update, compaction_trigger, unknown tag) was
rejected where upstream ignores the unknown field; (5)
untagged image/audio references accepted a duplicated
image_url / file_id by first-spelling instead of falling
through the untagged variants. All now strict serde-form
errors (or the upstream degradation) in codex_models.ml:
req_opt_string_r for required Options, per-arm known-field
duplicate checks in response_item_of_json with passthrough
validated only on carrying arms, duplicate checks in the
nested decoders, provenance_of_json_result /
content_item_metadata_of_json_result feeding the
DefaultOnError degradation, and untagged_reference variant
fall-through (valid fixtures unchanged; three probe fixtures
that appended a single copy of an absent field were corrected
to true duplicates after the first fixed run showed 3 FAIL).
Controls pin upstream defaults: defaulted Option fields
absent, required Option fields null, unknown tag -> Other,
unknown extra and duplicate unknown fields ignored, forged
passthrough host records (cell_id / executed_tool_calls /
tool_calls_complete) dropped on reload, DefaultOnError
degradation of content_token_count / content_item_kinds,
untagged wrong-typed image_url falling back to file_id,
compaction_summary alias, custom reasoning effort.
Registered divergence, not probed: an unknown future tag
keeps the raw object in Other_item where upstream
serde(other) drops the payload. ococ overlap registered
only; nothing reused.

Selftest round 63: TMPDIR=~/workspace/.tmp-cache/protocol63
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol63/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,019 ok, 0 FAIL, "all self-checks passed" (+28 over the
2,991 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 2,999 ok / 20 FAIL, exactly the
deviations above; runs CPU-starved by concurrent tracks and
/tmp tmpfs pressure required TMPDIR under the workspace
cache). Remaining primary body occurrences 0 (unchanged).

Round 64 (session meta / turn context negative probes;
primary occurrence already 0, unchanged): 26 new adversarial
probes in the new sibling file
codex_session_turn_context_negative_probes.ml over the
SessionMeta / SessionMetaLine / TurnContextItem interiors
registered lenient in round 62 (protocol.rs; SessionSource /
SubAgentSource, BaseInstructions provenance, dynamic tools,
selected capability roots, HistoryPosition,
SessionContextWindow, GitInfo, AskForApproval / granular,
PermissionProfile vs legacy SandboxPolicy vs split
RawFileSystemSandboxPolicy, approvals reviewer, active
profile, collaboration mode, cyber access program), each
triggered valid and adversarial through the rollout-replay
main path (session_meta_line_of_json /
turn_context_item_of_json, session_meta_of_json direct) plus
session_meta_gate / turn_context_gate sub-paths re-exported
from the binary protocol entry; wiring registry 8 points,
every registered point has a caller. First run: 3,022 ok /
26 FAIL (24 probes + 2 binary-entry gates; the 2 controls
and count pin passed), all real deviations verified against
upstream protocol.rs / dynamic_tools.rs / permissions.rs /
sanitized_git_url.rs: (1) required session scalars
(id / timestamp / cwd / originator / cli_version, direct
session_id) and turn scalars (cwd / approval_policy / model)
fabricated empty or downgraded (bogus approval to
on-request); (2) malformed provenance cleared to None
(creator / fork / parent / agent / memory fields, flags and
u64 ordinals wrong-typed or negative, thread_source /
history_mode / multi_agent_version, model_provider,
base_instructions and its provenance, history_base
fabricated zeros, context_window, git interior); (3) list
elements filtered instead of rejected (runtime workspace
roots, selected capability roots, direct-only namespaces,
disabled plugins) and dynamic_tools wrong shape cleared,
canonical function specs fabricated; (4) session source bad
content defaulted to vscode, thread_spawn parent/depth
fabricated, legacy sub_agent spelling honoured as subagent
instead of serde(other) Unknown; (5) turn constraint fields
cleared (reviewer, active profile, collaboration,
multi-agent, cyber program, effort, summary, turn ids,
realtime flag); (6) a malformed permission_profile fell
back to legacy sandbox grants, and malformed sibling
sandbox / split policies were ignored when a valid profile
won; (7) duplicate known fields let the first spelling win
on the direct meta and turn wires (including the agent_type
alias), while the line wire kept the first spelling where
upstream Value flatten keeps the last. All now strict
serde-form errors in codex_protocol_types.ml (rewritten
session_meta_of_json / session_meta_line_of_json with
recursive Value duplicate collapse and session_id insertion
/ turn_context_item_of_json, strict session_source_of_json /
sub_agent_source_of_json, git_info_of_json_result) plus
base_instructions duplicate check in codex_models.ml; the
split-policy raw-shape vs path-conversion distinction keeps
the upstream restricted fallback (first fixed run 3,046 ok /
2 FAIL showed fs_policy_of_json conflating the two, fixed by
raw-shape classification). Controls pin upstream defaults
and degradations: Option/default fields absent, line
session_id fallback and duplicate last-spelling-wins,
serde(other) unknown source, ThreadSource feature label,
agent_type alias alone, sanitized repository_url malformed
string to None, relative session cwd, on-failure approval
alias, custom reasoning effort, summary absent, malformed
split path restricted fallback, unknown extra and duplicate
unknown fields ignored. Registered divergences, not probed:
thread ids are UUIDs upstream but the occx wire carries
plain strings, and a relative turn cwd may resolve against
the AbsolutePathBuf guard base upstream. ococ overlap
registered only; nothing reused.

Selftest round 64: TMPDIR=~/workspace/.tmp-cache/protocol64
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol64/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,048 ok, 0 FAIL, "all self-checks passed" (+29 over the
3,019 pre-round total: 26 probes + count pin + 2
binary-entry gates; first pre-fix run 3,022 ok / 26 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks and /tmp tmpfs pressure required TMPDIR
under the workspace cache for the run as well). Remaining
primary body occurrences 0 (unchanged).

Round 65 (user input negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_user_input_negative_probes.ml over the
UserInput / TextElement wire (protocol/src/user_input.rs;
flattened untagged ImageReference / AudioReference and
ImageDetail from models.rs), each triggered valid and
adversarial through the main path (Models.user_input_of_json,
event_msg_of_json user_message for nested text_elements)
plus the user_input_gate sub-path re-exported from the
binary protocol entry; wiring registry 6 points, every
registered point has a caller. First run: 3,065 ok /
11 FAIL (10 probes + 1 binary-entry gate; the remaining
16 probes and count pin passed), all real deviations
verified against upstream user_input.rs / models.rs:
(1) duplicate known fields let the first spelling win on
every arm (type / text / text_elements / path / name /
detail, element byte_range / placeholder, range start /
end), so a forged second skill/mention path or arm tag
was silently dropped instead of a serde duplicate-field
error; (2) a ByteRange start at 2^62 wrapped to a negative
OCaml int through Int64.to_int instead of being
intercepted. All now strict serde-form errors in
codex_models.ml: per-arm duplicate checks in
user_input_of_json (flattened untagged reference fields
keep the round 63 fall-through, only type/detail are
arm-owned), duplicate checks in text_element_of_json_result
and its byte_range interior, and a max_int bound on range
offsets. Controls pin upstream defaults and degradations:
text_elements / detail / placeholder absent or null,
untagged duplicated-url fall-through to file_id, both url
and file_id present resolving inline, unknown extra /
duplicate unknown / other-arm fields ignored, start > end
accepted (no ByteRange ordering constraint upstream),
empty strings accepted. Registered divergence, not probed
as upstream-accept: ByteRange is usize upstream but occx
stores OCaml int, so offsets above max_int are rejected
fail-closed. ococ overlap registered only; nothing reused.

Selftest round 65: TMPDIR=~/workspace/.tmp-cache/protocol65
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol65/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,076 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,048 pre-round total: 26 probes + count pin + 1
binary-entry gate; first pre-fix run 3,065 ok / 11 FAIL,
exactly the deviations above; runs CPU-starved by
concurrent tracks and /tmp tmpfs pressure required TMPDIR
under the workspace cache for the run as well). Remaining
primary body occurrences 0 (unchanged).

Round 66 (model catalog negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_model_catalog_negative_probes.ml over the
ModelInfo / ModelPreset catalog wire (protocol/src/
openai_models.rs), each triggered valid and adversarial
through the main path (Openai.model_info_of_json /
model_preset_of_json, catalog array via
deserialize_model_infos_with_legacy_base_json) plus the
model_catalog_gate sub-path re-exported from the binary
protocol entry; wiring registry 6 points, every registered
point has a caller. First run: 3,077 ok / 27 FAIL (25 probes
+ count pin + 1 binary-entry gate; the defaults control
passed), all real deviations verified against upstream
openai_models.rs: model_info_of_json and model_preset_of_json
were total decoders that always returned Ok -- duplicate
known fields let the first spelling win (slug / shell_type /
visibility / priority / truncation / context_window and the
preset identity), required identity / capability / limit
fields were fabricated from defaults, unknown shell /
visibility / summary / verbosity / layout / patch / web-search
/ truncation-mode / modality variants degraded to
capability-bearing defaults or were filtered from lists,
malformed reasoning levels / service tiers / availability
nux / upgrade interiors were cleared or defaulted, wrong-typed
Option and default fields were silently cleared, an i32
priority outside its bounds was accepted, and one malformed
catalog entry was dropped by filter_map instead of failing
the ModelsResponse array. All now strict serde-form errors:
model_info_validate_r / model_preset_validate_r in
codex_openai_models.ml (duplicate, required, type, enum,
i32/i64 and nested-interior checks reusing the round 52-54
validators) run before the total decoders fill fields, and
deserialize_model_infos_with_legacy_base_json propagates the
first entry error. One pre-existing selfcheck model/list
fixture was completed with the upstream-required fields it
had omitted. Controls pin upstream defaults and
degradations: Option / serde-default fields absent or null,
shell-type aliases, custom reasoning efforts, unknown
tool_mode / multi_agent_version selectors degrading to None
(deserialize_optional_model_selector) while wrong-typed
selectors error, unparseable upgrade retirement_at degrading
to None, guardian future modes, unknown extra / duplicate
unknown fields ignored, empty slug and negative i64 windows
accepted. Registered divergence, not probed as
upstream-accept: guardian / access-program / model_messages
interiors keep their upstream-tolerant total decoders (only
the object-or-null shape is strict). ococ overlap registered
only; nothing reused.

Selftest round 66: TMPDIR=~/workspace/.tmp-cache/protocol66
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol66/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,104 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,076 pre-round total: 26 probes + count pin + 1
binary-entry gate; first pre-fix run 3,077 ok / 27 FAIL,
exactly the deviations above plus the count pin; runs
CPU-starved by concurrent tracks and /tmp tmpfs pressure
required TMPDIR under the workspace cache for the run as
well). Remaining primary body occurrences 0 (unchanged).

Round 67 (turn input negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_turn_input_negative_probes.ml over the
turn-input wire (protocol/src/turn_input.rs TurnInput /
AnnotatedResponseItem / ResponseItemAnnotations /
InjectedResponseItem / ItemRetention / TurnAttribution),
each triggered valid and adversarial through the main path
(Proto.turn_attribution_of_json_result inside turn_started,
Surface.annotated/injected/turn_input_of_json) plus the
turn_input_gate sub-path re-exported from the binary
protocol entry; wiring registry 6 points, every registered
point has a caller. The TurnInput externally tagged codec
was absent and is added strict in
codex_protocol_turn_permission_event_surface.ml (UserInput
struct variant with required-Option client_id, ResponseItem,
AnnotatedResponseItem, InterAgentCommunication arms).
First run: 3,123 ok / 9 FAIL (9 probes; the other 17
probes, count pin and binary-entry gate passed), all real
deviations verified against upstream turn_input.rs:
(1) TurnAttribution required Option fields without a serde
default (turn_trigger / parent_turn_id /
initiating_agent_path / root_turn_id) were fabricated as
None when absent -- only client_turn_id carries
#[serde(default)] upstream, so the round 55 probe that
pinned absent turn_trigger as accepted was corrected;
(2) response_item_annotations_of_json was total: a
wrong-typed retain degraded to false, an unknown kind
spelling cleared to None, duplicate retain/kind let the
first spelling win, and a non-object annotations value
(null / string / array) defaulted instead of erroring;
(3) annotated duplicate item/annotations let the first
spelling win; (4) the wrapped injected form kept the
first duplicate spelling where upstream reads a
serde_json::Value first, collapsing duplicate keys
last-spelling-wins at every level. All now strict
serde-form errors (or the upstream Value collapse) in
codex_protocol_types.ml and
codex_protocol_turn_permission_event_surface.ml (valid
fixtures unchanged). Controls pin upstream defaults and
degradations: client_turn_id and annotation fields absent,
required Options null, annotations absent or empty, kind
null, raw injected item ignoring a forged retention
sibling while keeping Unspecified retention, the
serde(skip) unspecified retention unspellable in wrapped
form, unknown extra / duplicate unknown fields ignored,
all four TurnInput arms valid. Registered divergence,
not probed: none new. ococ overlap registered only;
nothing reused.

Selftest round 67: TMPDIR=~/workspace/.tmp-cache/protocol67
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol67/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,132 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,104 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,123 ok / 9 FAIL, exactly the
deviations above; runs CPU-starved by concurrent tracks
and /tmp tmpfs pressure required TMPDIR under the workspace
cache for the run as well). Remaining primary body
occurrences 0 (unchanged).

Round 68 (dynamic tool negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_dynamic_tool_negative_probes.ml over the
dynamic-tool wire (protocol/src/dynamic_tools.rs
DynamicToolSpec / DynamicToolFunctionSpec /
DynamicToolNamespaceSpec / DynamicToolNamespaceTool /
DynamicToolResponse / DynamicToolCallResult /
DynamicToolCallOutputContentItem, normalize_dynamic_tool_specs
/ group_dynamic_tools_by_namespace /
deserialize_dynamic_tool_specs), each triggered valid and
adversarial through the main path
(Payloads.dynamic_tool_call_result_of_json,
Proto.normalize_dynamic_tool_specs,
Proto.dynamic_tool_spec_of_json_result,
Proto.session_meta_of_json) plus the dynamic_tool_gate
sub-path re-exported from the binary protocol entry; wiring
registry 5 points, every registered point has a caller.
Rounds 54/60/62/64 already closed the
dynamic_tool_call_response and dynamic_tool_call_request
events, the rollout dynamic_tools_updated catalog and the
session-meta dynamic_tools shape; this round covers the
untagged result reply and the normalize catalog path. First
run: 3,144 ok / 16 FAIL (15 probes + binary-entry gate; the
count pin and 11 probes passed), all real deviations verified
against upstream dynamic_tools.rs: (1)
dynamic_tool_call_result_of_json was total -- malformed
content items were dropped by list_map, a missing or
wrong-typed success was defaulted false in both the content
and structured arms, a structured payload shadowed the error
arm instead of falling through, duplicate known fields let
the first spelling win, and malformed output items (duplicate
tag/field, wrong-typed or missing tag, missing payload field)
were accepted inside contentItems; (2)
normalize_dynamic_tool_specs fabricated legacy identity
(missing name / description / inputSchema became empty / null),
silently cleared wrong-typed legacy namespace / deferLoading
/ exposeToContext (un-namespacing the tool), read a present
but non-string type tag as legacy, turned non-object entries
into empty functions, let duplicate keys first-spelling-win
where upstream reads serde_json::Value (last-spelling-wins),
and decoded canonical function / namespace specs through the
total decoder (missing identity fabricated, deferLoading
null / wrong type defaulted, unknown nested namespace-tool
variants ignored). All now strict serde-form semantics:
untagged variant-try in declaration order with fallthrough to
a matching later arm and dynamic_tool_call_result_success in
codex_event_payloads.ml; Value duplicate collapse, presence-
based legacy/canonical classification, strict legacy and
canonical decoders, typed group_dynamic_tools_by_namespace
and deserialize_dynamic_tool_specs in
codex_protocol_types.ml (valid fixtures unchanged). One probe
fixture was corrected after the second run (3,159 ok / 1
FAIL): content+structured arms sharing a duplicated success
key is a duplicate-field error upstream, not first-variant-
wins; the corrected fixture pins first-variant-wins without
the duplicate. Controls pin upstream defaults and
degradations: untagged fallthrough to the error arm, unknown
extra / duplicate unknown fields ignored (including duplicate
success beside a lone errorMessage), structuredContent null
accepted as a present Value, Option fields (outputSchema,
legacy namespace / deferLoading / exposeToContext) absent or
null, deferLoading serde default, legacy grouping first-seen
order interleaved with flat tools and deferLoading defaulting
to not exposeToContext (upstream session-meta legacy test
fixture), mixed canonical/legacy catalogs rejected, empty
catalog and empty namespace tools accepted, wire roundtrip.
Registered divergence, not probed as upstream-accept: the
auxiliary / pubfn-residual raw-JSON normalize and deserialize
spellings (sort-and-dedupe in
codex_protocol_auxiliary_types.ml, wrapped by
codex_pubfn_residual_protocol.ml) keep their registry shapes;
the typed Proto.normalize_dynamic_tool_specs /
deserialize_dynamic_tool_specs are the semantic path, and
session-meta duplicate dynamic_tools keys stay strict-
rejected by the earlier dynamic_tools_strict_r layer instead
of collapsing as Value. ococ overlap registered only;
nothing reused.

Selftest round 68: TMPDIR=~/workspace/.tmp-cache/protocol68
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol68/build occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,160 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,132 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,144 ok / 16 FAIL, exactly the
deviations above plus the binary-entry gate; runs
CPU-starved by concurrent tracks and /tmp tmpfs pressure
required TMPDIR under the workspace cache for the run as
well). Remaining primary body occurrences 0 (unchanged).

Round 69 (request-permissions negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes
in the new sibling file
codex_request_permissions_negative_probes.ml over the
request-permissions args / response / profile wire
(protocol/src/request_permissions.rs PermissionGrantScope /
RequestPermissionProfile / RequestPermissionsArgs /
RequestPermissionsResponse, over models.rs NetworkPermissions
/ FileSystemPermissions), each triggered valid and
adversarial through the main path
(Payloads.request_permissions_args_of_json,
Payloads.request_permissions_response_of_json,
Payloads.request_permission_profile_of_json,
Proto.event_msg_of_json) plus the request_permissions_gate
sub-path re-exported from the binary protocol entry; wiring
registry 5 points, every registered point has a caller.
Round 53 already closed the request_permissions event
envelope and round 49 the additional-profile interior; this
round covers the tool args a model emits and the grant
response a client replies with. First run: 3,175 ok / 13
FAIL (12 probes + binary-entry gate; the count pin and 14
probes passed), all real deviations verified against
upstream request_permissions.rs / models.rs: (1)
RequestPermissionProfile is deny_unknown_fields upstream but
delegated to the non-denying AdditionalPermissionProfile
decoder, so a forged extra field or the app-server camelCase
fileSystem spelling was silently ignored on the args,
response and event paths; (2) the args decoder cleared a
present wrong-typed environment_id (either spelling) or
reason to None and let duplicate environment_id /
environmentId / reason / permissions first-spelling-win;
(3) the response decoder degraded a bogus or wrong-typed
scope to a turn grant, cleared a wrong-typed
strict_auto_review to false, and let duplicate scope /
strict_auto_review / permissions first-spelling-win. All now
strict serde-form semantics in codex_event_payloads.ml
(valid fixtures unchanged). One correction in the other
direction: reason is Option + skip_serializing_if none with
no default upstream, so an absent reason parses as None
(serde Option missing-as-None, the round-57 correction);
the round-53 event layer required reason present, now
defaulted in codex_protocol_types.ml and the round-53 probe
updated. Controls pin upstream defaults and degradations:
Args / Response / NetworkPermissions have no
deny_unknown_fields (unknown extra and duplicate unknown
fields ignored, including a forged reply_id sibling on
args), Option fields (environment_id, reason, network,
file_system, enabled) absent or null, a present-but-empty
network / file_system arm is still a non-empty request,
scope defaults to turn and strict_auto_review to false only
when absent, the environment alias pair collides in either
combination, file_system untagged canonical / legacy arms
reject mixed spellings with strict depth / roots / entries,
profile conversion to and from AdditionalPermissionProfile
preserves provenance, canonical serialization (environment_id
spelling, reason / strict_auto_review omission) and wire
roundtrip. Registered divergence, not probed as
upstream-accept: none new. ococ overlap registered only;
nothing reused.

Selftest round 69: TMPDIR=~/workspace/.tmp-cache/protocol69
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol69/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,188 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,160 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,175 ok / 13 FAIL, exactly the
deviations above plus the binary-entry gate; runs
CPU-starved by concurrent tracks). Remaining primary body
occurrences 0 (unchanged).

Round 70 (plan-tool negative probes; primary occurrence
already 0, unchanged): 26 new adversarial probes in the new
sibling file codex_plan_tool_negative_probes.ml over the
plan-tool wire (protocol/src/plan_tool.rs StepStatus /
PlanItemArg / UpdatePlanArgs), each triggered valid and
adversarial through the main path
(Payloads.update_plan_args_of_json, Proto.event_msg_of_json)
plus the update_plan_gate sub-path re-exported from the
binary protocol entry; wiring registry 4 points, every
registered point has a caller. Round 55 already closed the
plan_update event envelope; this round covers the update_plan
tool arguments a model emits (core parse_update_plan_arguments
is a bare serde_json::from_str). First run: 3,196 ok / 20
FAIL (19 probes + binary-entry gate; the count pin and 7
probes passed), all real deviations verified against upstream
plan_tool.rs: the args decoder never returned Error -- a
missing / wrong-typed plan degraded to an empty plan, a
missing / wrong-typed step to the empty string, a bogus /
missing / wrong-typed status silently to pending, a
wrong-typed explanation cleared to None, the
deny_unknown_fields boundary on both structs was ignored
(forged extra fields and duplicate known fields first-win),
and serialization omitted a None explanation where upstream
Option without skip_serializing_if emits null (the event
layer patched the null back in). All now strict serde-form
semantics in codex_event_payloads.ml (new
plan_item_arg_of_json; valid fixtures unchanged); the
plan_update event decoder strips the envelope type tag
before the strict args decoder and the serializer patch is
removed in codex_protocol_types.ml. Controls pin upstream
semantics: explanation is serde(default) Option (absent or
null is None, present empty string is Some), an empty plan
and an empty step string are valid (no upstream validation),
all three snake_case statuses parse distinctly, canonical
serialization always carries explanation (null when None)
with wire roundtrip, and the event main path still accepts
the valid wire. Registered divergence, not probed as
upstream-accept: none new. The tools track keeps its own
parse_update_plan_args copy; overlap registered only,
nothing reused.

Selftest round 70: TMPDIR=~/workspace/.tmp-cache/protocol70
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol70/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,216 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,188 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,196 ok / 20 FAIL, exactly the
deviations above plus the binary-entry gate; runs
CPU-starved by concurrent tracks and one VM restart).
Remaining primary body occurrences 0 (unchanged).

Round 71 (request-user-input negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes
in the new sibling file
codex_request_user_input_negative_probes.ml over the
request-user-input wire (protocol/src/request_user_input.rs
Args / Question / Option / Answer / Response / Event), each
triggered valid and adversarial through the main path
(Payloads.request_user_input_args_of_json,
Payloads.request_user_input_response_of_json,
Proto.event_msg_of_json) plus the request_user_input_gate
sub-path re-exported from the binary protocol entry; wiring
registry 6 points, every registered point has a caller.
Round 53 closed the event envelope, but its strict form
overshot the upstream custom Deserialize, and the
model-emitted Args / client Response had types with no
decoder. First run: 3,225 ok / 19 FAIL (18 probes +
binary-entry gate; the count pin and 8 probes passed), all
real deviations verified against upstream
request_user_input.rs and its tests: a missing / null event
isBlocking was rejected where the wire struct reads
Option<bool> unwrap_or(true) (legacy default pinned by
upstream request_user_input_tests.rs), a missing
autoResolutionMs / question options was rejected where a
plain Option reads None, duplicate known fields first-won
on the event / question / option structs, and the new
Args / Response codecs (added in the lib fallback style)
never returned Error -- missing / wrong-typed isBlocking
defaulted false, missing questions / answers degraded to
empty, negative / float autoResolutionMs passed or
cleared, malformed questions and answers were silently
dropped or emptied. All now strict serde-form semantics in
codex_event_payloads.ml (args / response decoders added,
question strict form corrected) and
codex_protocol_types.ml (event strict form corrected); the
round 53 approval probe that pinned missing-isBlocking
rejection now pins the upstream legacy-true default.
Controls pin upstream semantics: Args isBlocking is a plain
bool (missing / null / snake_case spelling errors, unlike
the event), autoResolutionMs is Option<u64> on both Args
and Event, isOther / isSecret are serde(default) bools
(snake_case spelling ignored, null errors), unknown fields
are ignored everywhere on this wire (no
deny_unknown_fields), a duplicate response map key is
last-wins (HashMap) while a duplicate derive field errors,
a forged reply_id is ignored and never re-emitted, and
serialization skips None autoResolutionMs / options with
wire roundtrip. Registered divergence, not probed as
upstream-accept: event unknown fields are preserved in the
occx extra list and re-emitted (upstream drops them);
autoResolutionMs above i64 max errors (int64 storage).
ococ overlap registered only; nothing reused.

Selftest round 71: TMPDIR=~/workspace/.tmp-cache/protocol71
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol71/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,244 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,216 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,225 ok / 19 FAIL, exactly the
deviations above plus the binary-entry gate; one run died
on a full /tmp tmpfs before TMPDIR was set for the exe,
runs CPU-starved by concurrent tracks). Remaining primary
body occurrences 0 (unchanged).

Round 72 (extension-item negative probes; primary
occurrence already 0, unchanged): 26 new adversarial
probes in the new sibling file
codex_extension_item_negative_probes.ml over the
extension-item wire (ext/items/src/lib.rs ExtensionItem
internally tagged by kind, image_generation.rs
ImageGenerationItem / GeneratedImageRef /
ImageGenerationFailure / ImageGenerationInputImage,
sleep.rs SleepItem, web_search.rs WebSearchItem /
WebSearchAction), each triggered valid and adversarial
through the main path (Payloads.extension_item_of_json,
the TurnItem Extension arm) plus the extension_item_gate
sub-path re-exported from the binary protocol entry;
wiring registry 6 points, every registered point has a
caller. Round 54 closed the snake_case
image_generation_end event, a different wire; no earlier
round covered this envelope. First run: 3,248 ok / 24
FAIL (23 probes + binary-entry gate; the count pin and
3 probes passed), all real deviations verified against
upstream ext/items: the envelope and payload decoders
never returned Error for a known kind -- missing /
wrong-typed id, status, query and durationMs were
fabricated empty / zero (a negative durationMs passed),
wrong-typed Option fields (revisedPrompt,
transparentBackground, savedPath, savedPathUri,
savedPathDisplay, generationId, action fields) cleared
to None, a forged failure was swallowed by opt_map, an
invalid savedPathUri cleared, malformed inputImages
elements were dropped and their path / sha256 provenance
fabricated, a malformed web action degraded to Other
(serde(other) covers only an unknown tag string),
non-string queries elements were dropped, duplicate
known fields (including the kind / type tags and a lone
duplicated fileId / result) first-spelling-won, duplicate
imageMetadata keys were kept instead of map last-wins,
and serialization omitted None transparentBackground /
failure / action / results / action fields where upstream
Option without skip_serializing_if emits null. All now
strict serde-form semantics in codex_event_payloads.ml
(valid fixtures unchanged). Controls pin upstream
defaults and degradations: no deny_unknown_fields
anywhere on this wire (unknown and duplicate-unknown
fields ignored), Option fields absent or null, the
untagged flattened GeneratedImageRef tries File first
(transitional fileId + result keeps the file reference;
a null / wrong-typed / duplicated fileId beside a valid
result falls through to Inline, and vice versa),
imageMetadata is DefaultOnError (malformed shapes
default to an empty map), an unknown WebSearchAction
type degrades to Other ignoring its payload, results
elements stay opaque Values, the serde(skip)
imagegenRequestId is ignored on input and never
emitted, and serialization skips savedPath /
savedPathDisplay / empty inputImages / empty
imageMetadata with wire roundtrip. Registered
divergence, not probed as upstream-accept: durationMs
above i64 max errors (int64 storage); the round-54
image_generation_end strict wrappers keep their
required-but-nullable resetsAt / pathUri form. ococ
overlap registered only; nothing reused.

Selftest round 72: TMPDIR=~/workspace/.tmp-cache/protocol72
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol72/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,272 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,244 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,248 ok / 24 FAIL, exactly the
deviations above plus the binary-entry gate; runs
CPU-starved by concurrent tracks). Remaining primary
body occurrences 0 (unchanged).

Round 73 (message-item negative probes; primary
occurrence already 0, unchanged): 26 new adversarial
probes in the new sibling file
codex_message_item_negative_probes.ml over the TurnItem
message-arm wire (items.rs UserMessageItem /
FunctionCallOutputItem / HookPromptItem /
HookPromptFragment / AgentMessageItem /
AgentMessageContent, items/display.rs
AgentMessageDisplay / AnswerAnnotation / BlockReason /
PromptWellbeingResult / StoredModeration,
AsyncUserInputQuestion deny_unknown_fields,
MessageFileEnvironment, memory_citation.rs
MemoryCitation), each triggered valid and adversarial
through the main path (Items.turn_item_of_json) plus
the message_item_gate sub-path re-exported from the
binary protocol entry; wiring registry 8 points, every
registered point has a caller. Round 57 closed the
Plan / Reasoning / ImageView / ImageGeneration /
review-mode / FileChange / McpToolCall /
ContextCompaction arms and round 72 the Extension arm;
these four message arms were still total decoders.
First run: 3,275 ok / 25 FAIL (24 probes + binary-entry
gate; the count pin and 2 probes passed), all real
deviations verified against upstream items.rs and
items/display.rs: the four item decoders never returned
Error -- missing / wrong-typed id, name, content,
output and fragments were fabricated empty, wrong-typed
Option fields (client_id, namespace, phase, delivery,
cwd) cleared to None, near-miss kind / phase / delivery
enums degraded, malformed content elements, questions,
citations and file environments were dropped or zeroed,
duplicate known fields (including the type tag)
first-spelling-won, the annotation subject defaulted
to answer and trustedContacts to check, protectionType
was fabricated empty, a wrong-typed trustedAccess
cleared, malformed wellbeing results were kept with
fabricated identity and dropped scores / labels, and a
missing / wrong-typed moderated flag read as
unmoderated (fail-open). All now strict serde-form
semantics in codex_items.ml and codex_event_payloads.ml
(memory citation; valid fixtures unchanged). Controls
pin upstream defaults and degradations: no
deny_unknown_fields on the item structs (unknown and
duplicate-unknown fields ignored) except
AsyncUserInputQuestion which denies them, Option fields
absent-or-null are None, is_steer is serde(default) bool
skipped when false, the serde(skip) content_format /
rendering / fragment metadata fields are ignored on
input and never emitted, an unreadable display
instruction fails closed (moderated forced true,
display dropped) rather than erroring the item, an
invalid wellbeing list is dropped whole without
clearing the flag, scores are a BTreeMap (duplicate
keys last-wins, sorted), and wire roundtrip holds for
all four arms. Registered divergence, not probed as
upstream-accept: MessagePhase skill / mention struct
variants are valid upstream but the occx phase type
carries only the three unit variants (round 56), so
only string near-miss / wrong-type phases are asserted.
ococ overlap registered only; nothing reused.

Selftest round 73: TMPDIR=~/workspace/.tmp-cache/protocol73
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol73/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,300 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,272 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,275 ok / 25 FAIL, exactly the
deviations above plus the binary-entry gate; one run
died on a service restart, runs CPU-starved by
concurrent tracks). Remaining primary body occurrences
0 (unchanged).

Round 74 (retained-context evidence negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes in
the new sibling file codex_retained_context_negative_probes.ml
over the retained-context evidence wire (history
retained_context.rs RetainedContext checkpoint +
RetainedContextEvent, retained_source.rs RetainedSource,
sender_user_messages.rs, heartbeat.rs UserInputOrigin,
GuardianRetentionPolicy / MessagePhase), each triggered valid
and adversarial through the main path
(Codex_rollout.rollout_item_of_json compacted /
retained_context arms) and the typed strict layer
(retained_context_strict_of_json /
retained_context_event_strict_of_json) plus the
retained_context_gate sub-path re-exported from the binary
protocol entry; wiring registry 8 points, every registered
point has a caller. Round 62 probed the rollout envelope tag
and accepted_file_audio evidence, but the compacted
checkpoint's retained_context was only checked to be an
object and the verified_answer / delivered_assistant_message
arms only had acceptance_order validated, so forged host
evidence was honoured. First run: 3,308 ok / 20 FAIL (19
probes + binary-entry gate; 7 controls passed), all real
deviations verified against upstream retained_context.rs /
retained_source.rs / sender_user_messages.rs / heartbeat.rs:
a checkpoint with missing verified_answers / incomplete, a
wrong-typed incomplete cleared toward complete evidence,
verified-answer and user-message identity fabricated,
heartbeat origin and phase near-misses degraded, ordered
provenance (order / inherited / revision) unchecked, accepted
audio / sender deliveries / family shapes unchecked,
message_retention thread_id unvalidated as a ThreadId UUID,
duplicate known fields first-spelling-won at both layers, the
verified / delivered event arms accepted missing identity /
text / complete, retained_source complete fabricated false
and its role / revision unchecked, and the typed layer
rejected an absent message_id that upstream Option reads as
None (over-strict). All now strict serde-form semantics:
validate-only validators in codex_rollout.ml wired into the
compacted and retained_context arms (raw payload preserved),
duplicate checks + message_id-absent + ThreadId validation in
codex_rollout_typed_payloads.ml, and required complete in
codex_history.ml retained_source_typed_of_json (valid fixtures
unchanged). Controls pin upstream defaults and degradations:
no deny_unknown_fields anywhere on this wire (unknown and
duplicate-unknown fields ignored), Option fields absent or
null are None, legacy checkpoints default
user_messages_incomplete to true and the other families to
empty / false / 0, origin / phase default and skip on
serialize while message_id emits null, file_ids is a
BTreeSet (duplicates deduped, sorted), acceptance_order is
optional on verified answers but required on delivered
messages, and wire roundtrip holds at both layers.
Registered divergences, not probed as upstream-accept:
MessagePhase skill / mention struct variants are valid
upstream but the occx phase type carries only the three unit
variants (round 56), and u64 orders above i64 max error in
the typed layer (int64 storage). Fail-open cluster closed:
forged verified answers, cleared incomplete flags and
heartbeat provenance on the main rollout path; fail-closed
over-strictness fixed: absent message_id. ococ overlap
registered only; nothing reused.

Selftest round 74: TMPDIR=~/workspace/.tmp-cache/protocol74
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol74/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,328 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,300 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,308 ok / 20 FAIL, exactly the
deviations above plus the binary-entry gate; one run died on
a full /tmp tmpfs and was rerun with TMPDIR under the cache,
runs CPU-starved by concurrent tracks). Remaining primary
body occurrences 0 (unchanged).

Round 75 (app-server envelope negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes in
the new sibling file
codex_app_server_envelope_negative_probes.ml over the
app-server JSON-RPC envelope wire (protocol/common.rs
ClientRequest / ServerRequest / ServerResponse /
ServerNotification internally / adjacently tagged envelopes,
rpc.rs RequestId String|Integer(i64)), each triggered valid
and adversarial through the main path (client_request_of_json),
the tagged payload layer (account_of_json, login params), the
server request / response / notification constructors and
decoders, plus the app_server_envelope_gate sub-path
re-exported from the binary protocol entry; wiring registry
11 points, every registered point has a caller. The round-13
common-envelope codecs were only exercised by positive surface
semantics, so a forged envelope was honoured. First run:
3,338 ok / 18 FAIL (17 probes + binary-entry gate; 9 controls
passed), all real deviations verified against upstream
common.rs / rpc.rs: duplicate method / id / params and
duplicate known params / nested / tagged fields
first-spelling-won (serde internally tagged enums error on
duplicate fields), required fields forged to null kept
(threadId null still scoped as a thread request), bool and
vec fields accepted wrong types, and RequestId accepted
non-JSON number spellings (0x10, +1, 01, 1_0). All now strict
serde-form semantics in
codex_app_server_common_envelope_codecs.ml: duplicate checks
in normalize_specs / normalize_tagged / envelope decoders,
required-null rejection with a Required_value kind for
JsonValue fields (guardian event, moderation metadata,
elicitation requestedSchema may be null), bool / vec shape
checks, strict i64 request-id spelling, and the previously
absent server_request_of_json / server_response_of_json /
server_notification_of_json wire decoders (valid fixtures
unchanged). Controls pin upstream defaults and degradations:
no deny_unknown_fields on envelope or params structs (unknown
and duplicate-unknown fields ignored), Option fields absent
or null are None, required-nullable sectionId must be present
but may be null, unit / nullable params accept absent or
null, string / negative / zero request ids are valid, and
wire roundtrip holds. Registered divergences, not probed as
upstream-accept: scope-only Pass_object params bodies kept as
typed wire without field validation (round 13), required-field
inner types beyond null / bool / vec shape not modelled by
the field specs, and i64 request ids above the OCaml int
range error (int storage). Fail-open cluster closed: forged
duplicate-method / null-threadId app-server envelopes on the
main decode path. ococ overlap registered only; nothing
reused.

Selftest round 75: TMPDIR=~/workspace/.tmp-cache/protocol75
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol75/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,356 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,328 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,338 ok / 18 FAIL, exactly the
deviations above plus the binary-entry gate; one run died on
a full /tmp tmpfs because TMPDIR was not passed to the exe and
was rerun with TMPDIR under the cache, runs CPU-starved by
concurrent tracks). Remaining primary body occurrences 0
(unchanged).

Round 76 (app-server v2 wire negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes in
the new sibling file
codex_app_server_v2_wire_negative_probes.ml over the
app-server v2 payload wire (protocol/v2 thread.rs /
thread_data.rs / command_exec.rs / fs.rs / permissions.rs /
config.rs: Turn, ThreadTurnsListParams, ThreadItemsListParams
+ untagged cursor, background terminals, ThreadResumeParams,
ThreadListParams, CommandExec / ProcessSpawn params, Fs
params + FsChangedNotification, command/permissions approval
params+response, managed-hooks requirements, MCP oauth login
+ external-agent-config detect / migration), each triggered
valid and adversarial through the main decode path of each
codec, plus the app_server_v2_wire_gate sub-path re-exported
from the binary protocol entry; wiring registry 18 points,
every registered point has a caller. Round 75 closed the
JSON-RPC envelope, but the round-15 v2 payload codecs were
only exercised by positive surface semantics, so a forged v2
wire was honoured. First run: 8 controls passed / 18 probes
FAIL (probe driver over the built library; the full pre-fix
selfcheck run was lost to a runtime restart that also dropped
the OCaml toolchain layer, restored from the cached debs),
all real deviations verified against upstream protocol/v2:
duplicate known / nested / array-element / cursor-anchor /
thread-environments fields first-spelling-won (serde derived
structs error on duplicate fields), required fields forged
to null kept (threadId / status / items / command / cwd /
hooks vec / authorizationUrl / changedPaths / nested rows,
and fs path null slipped the absolute-path validator which
treats null as absent), bool-default fields accepted wrong
types (deferImages string, tty number, recursive string),
the vec-skip-empty memory field accepted a string, and
serde-default vec / enum / string fields accepted null or
wrong-typed spellings (connectors, Interrupt, itemsView,
scope, kind). All now strict serde-form semantics in
codex_app_server_v2_wire_codecs.ml: duplicate checks in
normalize_specs / thread_items_list_cursor_of_json /
thread_of_json, required-null rejection, bool / vec shape
checks, and default-shape checks (a Null default marks a
default-Option field that may be null; vec / string / enum
defaults must keep their shape when present). Controls pin
upstream defaults and degradations: no deny_unknown_fields
on these structs (unknown and duplicate-unknown fields
ignored), Option fields absent or null are None, bool-default
false omitted, double-option spawn limits distinguish
omitted / null / value, default-Option loginId may be absent
or null, the untagged items cursor accepts an opaque string
or the item anchor, the thread-list cwd filter accepts one
or many with a double-option sectionId, and an empty resume
path reads as None. Registered divergences, not probed as
upstream-accept: required / optional inner types beyond
null / bool / vec / default shape are not modelled by the
field specs (a numeric threadId or string limit still
decodes), and Thread is Serialize-only upstream so its
duplicate-environments probe pins the typed-wire
normalization, not an upstream Deserialize. Fail-open
cluster closed: forged duplicate / null command-exec,
fs-path and thread-scoped v2 wires on the main decode path.
ococ overlap registered only; nothing reused.

Selftest round 76: TMPDIR=~/workspace/.tmp-cache/protocol76
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol76/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,384 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,356 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix probe run 8 ok / 18 FAIL, exactly the
deviations above, runs slowed by sqlite subprocess IO waits).
Remaining primary body occurrences 0 (unchanged).

Round 77 (app-server wire negative probes; primary
occurrence already 0, unchanged): 26 new adversarial probes in
the new sibling file
codex_app_server_wire_negative_probes.ml over the app-server
wire codecs (protocol/v2 user_verification.rs /
remote_control.rs / config.rs / realtime.rs /
model_provider_error.rs: UserVerificationProof /
VerifyResponse / EnrollResponse / StatusResponse /
ErrorDetails, RemoteControlClientsListParams,
ConfigReadParams, RequestHeader + BrowserUseRequirements,
ThreadRealtimeStartTransport + thread/realtime/start
ClientRequest envelope, ModelProviderError), each triggered
valid and adversarial through the main decode path of each
codec, plus the app_server_wire_gate sub-path re-exported
from the binary protocol entry; wiring registry 14 points,
every registered point has a caller. Rounds 75-76 closed the
JSON-RPC envelope and the v2 payload wire, but these
hand-written round-11 decoders were only exercised by
positive surface semantics, so a forged wire was honoured.
First run: 3,396 ok / 16 FAIL (15 probes + the binary-entry
gate; 8 controls and 4 already-strict adversarial probes
passed), all real deviations verified against upstream
protocol/v2: duplicate known fields first-spelling-won
everywhere (proof credentialId/signature, verify proof,
error type/reason, enroll/status credentialId, remote
environmentId/limit, config includeLayers/cwd, nested
header/requestHeaders/extension, transport type/callId,
model-provider type/field, client-request method/id --
provenance forgery), the all-Option/all-default structs
(ConfigReadParams, StatusResponse, BrowserUseRequirements)
accepted non-object wires as all-absent (total decoder
fail-open), BrowserUseRequirements kept wrong-typed
Option<bool> / origin-policy / origins spellings verbatim
and read a non-object extension as absent, the
remote-control limit accepted values past u32, and the
realtime ClientRequest accepted null/bool/float/object
request ids (RequestId is untagged String | Integer) plus
non-object params and duplicate transport/threadId
spellings. All now strict serde-form semantics in
codex_app_server_wire_codecs.ml: strict_struct
(require_object + duplicate known-field check) in every
decoder, variant-field duplicate checks on the internally
tagged transport / model-provider error, browser rest shape
validation, u32 limit bound, request-id shape, and realtime
params object/duplicate checks. Controls pin upstream
defaults and degradations: no deny_unknown_fields on the
response/params structs (unknown and duplicate-unknown
fields ignored), Option fields absent or null are None,
bool-default false omitted (includeLayers,
useVoiceBackendObserver), the internally tagged transport
ignores variant-foreign fields, limit spans the full u32
range, extension absent/null is None, and a null realtime
transport is the Option degradation. Registered
divergences, not probed as upstream-accept:
BrowserUseOriginPolicy inner fields and realtime params
fields beyond transport/threadId are carried verbatim
(shape/duplicate-checked only), and ClientRequest params
for non-realtime methods stay an opaque Value as upstream
JSONRPCRequest carries them. Fail-open cluster closed:
forged duplicate proof/error/transport/method wires and
non-object all-default wires on the main decode path. ococ
overlap registered only; nothing reused.

Selftest round 77: TMPDIR=~/workspace/.tmp-cache/protocol77
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol77/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,412 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,384 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,396 ok / 16 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 78 (app-server exec/policy/MCP wire negative probes;
primary occurrence already 0, unchanged): 26 new
adversarial probes in the new sibling file
codex_app_server_exec_policy_mcp_negative_probes.ml over
the v2 exec/policy/MCP wire codecs (protocol/v2
command_exec.rs / process.rs / permissions.rs sandbox
policy / config.rs config-requirements + network
requirements / mcp.rs elicitation schema, request,
response and server status / item.rs guardian approval
review action / turn.rs audio reference), each triggered
valid and adversarial through the main decode path of
each codec, plus the exec_policy_mcp_gate sub-path
re-exported from the binary protocol entry; wiring
registry 17 points, every registered point has a caller.
Rounds 75-77 closed the envelope, v2 payload and
app-server wire, but these hand-written round-16 decoders
were only exercised by positive surface semantics, so a
forged wire was honoured. First run: 3,423 ok / 17 FAIL
(16 probes + the binary-entry gate; 7 controls and 3
already-strict adversarial probes passed), all real
deviations verified against upstream protocol/v2:
duplicate known fields first-spelling-won in the
elicitation primitive/schema/request, audio and legacy
sandbox-access decoders (provenance forgery -- a second
challenge/url/access type spelling was silently
dropped), guardian execve source and networkAccess
protocol/port were never validated, applyPatch files /
execve argv / requestPermissions permissions accepted
non-string/non-object shapes, network requirements kept
wrong-typed Option<bool> / Option<u16> /
Option<Vec<String>> spellings and duplicate BTreeMap
domain keys verbatim, MCP status tools/resources,
startup durationMs, process-exited and command-exec
scalar fields kept wrong types, elicitation minLength
accepted values past u32, config-requirements allowLocal
accepted null/wrong types, and elicitation Option fields
forged to null were rejected although upstream Option
reads null as None (the one fail-closed deviation; the
other 15 are fail-open). All now strict serde-form
semantics in codex_app_server_v2_exec_policy_mcp_codecs.ml:
check_no_duplicates / check_no_duplicate_fields in the
hand-written decoders (anyOf+oneOf alias collision
included), scalar/vec/map shape validators on the
exec/process/guardian/network/status fields, BTreeMap
last-wins dedupe for domains/unixSockets, u32 length
bounds, and Option null-as-None in the elicitation
schema family. Controls pin upstream defaults and
degradations: no deny_unknown_fields outside the
elicitation schema family (unknown and duplicate-unknown
fields ignored, variant-foreign fields dropped), Option
fields absent or null are None, bool-default false
omitted (closeStdin), allowLocal defaults true, sandbox
defaults and the legacy fullAccess drop, the untagged
audio reference falls through a null url to fileId and
inline wins over fileId, the anyOf/oneOf alias, and
terminal-size u16 bounds. Registered divergences, not
probed as upstream-accept: inner record types beyond the
validated scalar/vec/map shapes (McpTool rows,
RequestPermissionProfile, ConfigRequirements vec element
types) are carried verbatim, and duplicate BTreeMap
property names in the elicitation schema keep serde map
last-wins. Fail-open cluster closed: forged duplicate
elicitation/audio/sandbox-access wires and unvalidated
guardian/network approval shapes on the main decode
path. ococ overlap registered only; nothing reused.

Selftest round 78: TMPDIR=~/workspace/.tmp-cache/protocol78
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol78/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,440 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,412 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,423 ok / 17 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 79 (app-server item/plugin wire negative probes;
primary occurrence already 0, unchanged): 26 new
adversarial probes in the new sibling file
codex_app_server_item_plugin_negative_probes.ml over
the v2 item/plugin wire codecs (protocol/v2 plugin.rs
skills/marketplace/plugin params, entries, interface,
source, share surface and summary / item.rs
ThreadItemPayload agent/user/mcp/sub-agent shapes,
McpToolCallAppContext, dynamic-tool result, call params
and content items / hook.rs HookHandlerMetadata /
shared.rs CodexErrorInfo, plus the core
AgentMessageModeration display contract in protocol
items/display.rs), each triggered valid and adversarial
through the main decode path of each codec, plus the
item_plugin_gate sub-path re-exported from the binary
protocol entry; wiring registry 22 points, every
registered point has a caller. Rounds 75-78 closed the
envelope, v2 payload, app-server wire and
exec/policy/MCP wire, but these round-17 decoders were
only exercised by positive surface semantics, so a
forged wire was honoured. First run: 3,451 ok / 17 FAIL
(16 probes + the binary-entry gate; 6 controls and 4
already-strict adversarial probes passed), all real
deviations verified against upstream protocol/v2 and
items/display.rs: normalize_specs is type-blind, so
required/optional String, bool, Vec<String> and i64
fields kept wrong types verbatim across plugin summary
(installed:"yes", keywords:[7], installedAt), interface,
source, share target/principal/context, marketplace and
skills params, plugin read/install/uninstall/skill-read
and share params/responses, agent/user/mcp/sub-agent
items, hook handler and dynamic-tool params/content;
phase/delivery/mcp-status/mcpAppUi enums were never
validated; AsyncUserInputQuestion ignored fields
although upstream is deny_unknown_fields; memory
citation line numbers accepted values past u32; the
hand-written moderation/display/annotation/block,
wellbeing and dynamic-result decoders read duplicate
known fields first-spelling-won (provenance forgery -- a
second moderated/mode/success spelling was silently
dropped); wellbeing scores kept duplicate BTreeMap keys
verbatim; and a null JsonValue arguments was rejected
although upstream accepts it (the one fail-closed
deviation; the other 15 are fail-open). All now strict
serde-form semantics in
codex_app_server_v2_item_plugin_codecs.ml:
check_no_duplicates in the hand-written decoders,
scalar/vec/i64/u32 shape validators on the item/plugin
fields, phase/delivery/status/display-mode enum
validation, deny_unknown on async questions, BTreeMap
last-wins sorted dedupe for wellbeing scores, and a
required-JsonValue spec (present null valid, absence
missing) for mcp/dynamic arguments. Controls pin
upstream defaults and degradations: no
deny_unknown_fields outside AsyncUserInputQuestion
(unknown and duplicate-unknown fields ignored,
variant-foreign fields dropped), Option fields absent
or null are None, availability defaults to AVAILABLE
with the ENABLED alias, disabledReason unknown strings
read as unknown (serde other), CodexErrorInfo unknown
or malformed structured wires read as other (untagged
catchall), an unreadable display leaves the answer
moderated and an invalid wellbeing list is dropped
without discarding the block, structuredContent counts
by presence even when null, arguments is any JsonValue,
and reasoningEffort is a custom string. Registered
divergences, not probed as upstream-accept:
ThreadItemPayload variants beyond agent/user/mcp/
sub-agent are carried verbatim, inner record types
beyond the validated scalar/vec shapes
(McpToolCallResult) are carried verbatim, and duplicate
fields inside the Value-carried display/wellbeing
payloads degrade (moderated/dropped) rather than
collapsing last-wins as serde_json Value parsing would.
Fail-open cluster closed: forged installed/enabled
plugin provenance, duplicate moderation/display/result
wires and unvalidated item/plugin scalar shapes on the
main decode path. ococ overlap registered only; nothing
reused.

Selftest round 79: TMPDIR=~/workspace/.tmp-cache/protocol79
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol79/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,468 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,440 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,451 ok / 17 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 80 (app-server thread/turn wire negative probes;
primary occurrence already 0, unchanged): 26 new
adversarial probes in the new sibling file
codex_app_server_thread_turn_negative_probes.ml over the
v2 thread/turn wire codecs (protocol/v2 thread.rs
ThreadStart/ForkResponse + ThreadSettingsUpdateParams /
turn.rs TurnEnvironmentParams + CyberAccessProgram /
model.rs ModelAccessPrograms + DaybreakAvailability and
core openai_models/access_programs.rs / realtime.rs
ThreadRealtimeAppendText/StartParams + ThreadRealtimeItem
/ item.rs ToolRequestUserInputParams / feedback.rs
FeedbackSaveParams/Response, plus ThreadSortKey and the
thread/turn start wrappers), each triggered valid and
adversarial through the main decode path of each codec,
plus the thread_turn_gate sub-path re-exported from the
binary protocol entry; wiring registry 17 points, every
registered point has a caller. Rounds 75-79 closed the
envelope, v2 payload, app-server wire, exec/policy/MCP
wire and item/plugin wire, but these round-17 decoders
were only exercised by positive surface semantics, so a
forged wire was honoured. First run: 3,476 ok / 20 FAIL
(19 probes + the binary-entry gate; 3 controls and 4
already-strict adversarial probes passed), all real
deviations verified against upstream protocol/v2 and core
access_programs.rs: normalize_specs is type-blind, so
required/optional String, bool, Vec<String> and i64/u64
fields kept wrong types verbatim across lifecycle
responses (model:7, disabledPluginIds:[7]), settings
update, turn environments, realtime append/start
(clientManagedHandoffs:"yes"), realtime items
(observedAtMs:"now"), tool-request params
(isBlocking:"yes", autoResolutionMs:-1) and feedback
(tags:{a:7}); approvalPolicy (incl. the core-only
on-failure alias and granular field shapes),
approvalsReviewer, sandbox (incl. legacy restricted
access), activePermissionProfile, collaborationMode,
summary/personality/handoff-mode/version/transport,
frame/presentation/outcome/mode/reason enums were never
validated; a non-string core daybreak_availability read
as Default although serde other absorbs only unknown
strings, core cyber dropped non-string elements and read
duplicate cyber first-spelling-won; BTreeMap tags and
channel prefixes kept duplicate keys verbatim; and legacy
spellings were not normalized (isBlocking null stayed
null instead of true, guardian_subagent and
multiAgentMode "none" kept alias spellings, collaboration
mode aliases and absent Settings options were carried
verbatim, and a custom multiAgentMode object was rejected
by the string-default spec although upstream accepts it).
All now strict serde-form semantics in
codex_app_server_v2_thread_turn_codecs.ml: scalar/vec/
i64/u64/u32 shape validators, approval/sandbox (reusing
the round-78 sandbox decoder)/profile/collaboration/
transport/presentation/frame validators with duplicate
checks on hand-written inner structs, core access
duplicate and element-type rejection, BTreeMap last-wins
sorted dedupe for tags and channel prefixes, and alias
normalization (guardian_subagent, multiAgentMode none,
collaboration mode aliases, isBlocking null). Controls
pin upstream defaults and degradations: no
deny_unknown_fields on these structs (unknown and
duplicate-unknown fields ignored, variant-foreign fields
dropped), Option fields absent or null are None, double
options distinguish omitted/null/value, serde defaults
fill, unknown daybreak strings read as Default and
unknown core cyber programs are dropped, malformed
instruction source paths are omitted by the projection,
and reasoningEffort is a custom string. Registered
divergences, not probed as upstream-accept: thread/turn
start inner fields beyond environments/multiAgentMode/
cyberAccessProgram are carried verbatim by the delegated
v2 specs, Thread/Turn rows inside lifecycle responses
and turns pages are carried verbatim beyond their spec
shapes, and sandbox/approval values are validated but
kept in their wire spelling rather than re-rendered.
Fail-open cluster closed: forged approval/sandbox/profile
provenance, duplicate core cyber wires and unvalidated
thread/turn scalar shapes on the main decode path. ococ
overlap registered only; nothing reused.

Selftest round 80: TMPDIR=~/workspace/.tmp-cache/protocol80
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol80/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,496 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,468 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,476 ok / 20 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks
and a runtime restart that dropped the OCaml toolchain
layer after the post-fix build). Remaining primary body
occurrences 0 (unchanged).

Round 81 (app-server absent-wire negative probes; primary
occurrence census complete, remaining 0): 26 adversarial
probes in codex_app_server_absent_wire_negative_probes.ml
over the round-27 absent-wire decoders (v1
LoginApiKeyParams / UserSavedConfig / SandboxSettings /
Tools / InterruptConversationResponse, v2
AccountSessionsLogoutParams, FeedbackParams,
AgentMessageDeltaExtension, the six Guardian*ReviewAction
structs, McpServerRefreshParams, ThreadTurns/ItemsListPage,
ConfigWriteErrorCode, ThreadRealtimeItemContent +
BemItemPresentation, and the protocol/v2/thread_list.rs
deferred-image surface), each triggered valid and
adversarial through the main decode path of each codec,
plus the absent_wire_gate sub-path re-exported from the
binary protocol entry; wiring registry 27 points, every
registered point has a caller. Rounds 75-80 closed the
envelope, v2 payload, app-server wire, exec/policy/MCP
wire, item/plugin wire and thread/turn wire, but these
round-27 decoders were only exercised by positive surface
semantics, so a forged wire was honoured. First run:
3,508 ok / 16 FAIL (16 probes; 6 controls split across
passing and failing probes, and several adversarial probes
passed pre-fix only because a required-present Option
rejected the wire for the wrong reason), all real
deviations verified against upstream v1.rs, v2/feedback.rs,
v2/item.rs, v2/realtime.rs and v2/thread_list.rs:
Vec<String> fields silently dropped non-string elements or
read a wrong-typed wire as empty (writableRoots, argv,
files, extraLogFiles, sourceEventIds), includeLogs read
"yes" as false, BTreeMap tags and imageMetadata kept
duplicate keys verbatim, the bem presentation index
defaulted to 0 when missing or forged, frame channels used
camelCase voiceTranscript although
ThreadRealtimeFrameChannels has no rename_all and the wire
field is voice_transcript (valid upstream wires rejected,
forged camelCase honoured), image-ref u32 fields accepted
negative / fractional / string values, deferred detail /
transparentBackground / savedPath / inputImages /
imageMetadata / failure / savedPathUri were type-blind,
the untagged ThreadListInput accepted any JSON without an
imageRef as a UserInput and tried Deferred before Input,
ThreadListEntry accepted any JSON at all, ThreadListTurn
never validated the flattened Turn or metadata page, and
duplicate known fields read first-wins although serde
derive rejects them. Conversely every Option field was
required-present although serde reads an absent Option as
None, so valid saved-config / sandbox-settings / feedback
wires with omitted options were rejected. All now strict
serde-form semantics in
codex_app_server_absent_wire_surface.ml: duplicate-known
checks on every struct and variant, absent-Option-is-None,
strict string-list / bool / u32 / i64 shape validators,
AbsolutePathBuf spelling checks for writableRoots and the
execve cwd, BTreeMap last-wins sorted dedupe for tags and
imageMetadata, voice_transcript wire name in both
directions, untagged ThreadListInput trying UserInput
before Deferred, deferred payload nested validation
(failure tag/limitId/resetsAt, input-image
path/pathUri/sha256, environment path URIs, absolute saved
image paths), and ThreadListItem/Entry/Turn shape
validation. Controls pin upstream defaults and
degradations: no deny_unknown_fields on these structs
(unknown and duplicate-unknown fields ignored,
variant-foreign fields dropped), Option fields absent or
null are None, serde defaults fill (writableRoots,
includeLogs, itemsRevision, detail, transparentBackground,
inputImages, imageMetadata), and empty params structs
accept unknown fields. Registered divergences, not probed
as upstream-accept: ThreadItem payload variants beyond the
round-79 codec and Turn inner fields beyond the v2 turn
specs are carried verbatim, metadata page entries are
carried verbatim beyond the page shape, and
AbsolutePathBuf wires are validated as absolute spellings
without resolving a deserialization base. Fail-open
cluster closed: forged approval/sandbox provenance in a
saved config, forged guardian review actions, duplicate
login/logout wires and unvalidated deferred-image shapes
on the main decode path. ococ overlap registered only;
nothing reused.

Selftest round 81: TMPDIR=~/workspace/.tmp-cache/protocol81
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol81/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,524 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,496 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,508 ok / 16 FAIL, exactly the
deviations above; one pre-fix run without TMPDIR died on
the 512M /tmp with No space left on device and was rerun
with TMPDIR under ~/workspace/.tmp-cache/protocol81, runs
CPU-starved by concurrent tracks). Remaining primary body
occurrences 0 (unchanged).

Round 82 (thread-data/realtime negative probes; primary
occurrence census complete, remaining 0): 26 adversarial
probes in codex_thread_data_realtime_negative_probes.ml
over the round-19 thread-data / realtime-history / mappers /
serde-helpers decoders (protocol/v2/thread_data.rs Thread
compatibility decoder, Turn, TurnError,
MisalignmentErrorDetails, SessionSource, ThreadHistoryMode,
ThreadSource, GitInfo, ThreadSection, ThreadStatus,
ThreadEnvironment; protocol/v2/realtime_history.rs
ThreadRealtimeListParams/Entry/ListResponse;
protocol/serde_helpers.rs empty-path and double-option),
each triggered valid and adversarial through the main
decode path of each codec, plus the thread_data_gate
sub-path re-exported from the binary protocol entry; wiring
registry 16 points, every registered point has a caller.
Rounds 75-81 closed the envelope, v2 payload, app-server
wire, exec/policy/MCP wire, item/plugin wire, thread/turn
wire and absent-wire surfaces, but these round-19 decoders
were only exercised by positive pins, so a forged wire was
honoured. First run: 3,536 ok / 15 FAIL (14 probes plus the
count pin, the probe list then holding 25 checks; the 26th
probe was split out of the serde-helpers check, both arms
failing pre-fix, and several adversarial probes passed
pre-fix only because a required-present Option rejected the
minimal base wire for the wrong reason), all real
deviations verified against upstream thread_data.rs,
realtime_history.rs, serde_helpers.rs, v2/thread.rs
(ThreadStatus), v2/turn.rs (TurnStatus), v2/shared.rs
(CodexErrorInfo), v2/environment.rs (ThreadEnvironment),
v2/item.rs (ThreadItem envelope) and
openai_models.rs (ReasoningEffort): duplicate known fields
read first-wins although serde derive rejects them,
wrong-typed scalars degraded to defaults (ephemeral "yes"
read false, createdAt "10" read 0, itemsView/status/
historyMode near-misses read Full / verbatim / legacy),
Option fields were type-blind (model 7, daybreakEnabled
"yes", recencyAt 1.5 read None), forged provenance was
honoured (source {"custom":123} / 123 / null read Unknown,
status {"type":"bogus"} and active without activeFlags
carried verbatim, reasoningEffort "" accepted), nested
section/gitInfo/environments shapes were unvalidated
(missing section name read "", git sha 7 read None,
environment roots kept non-strings), turn items accepted
any JSON, misalignment steer without a message read "",
codexErrorInfo 7 was carried, deserialize_empty_path_as_none
read 7 as None, deserialize_double_option read an absent
field as the explicit-null state, and the realtime-history
params/entry/response had no decode path at all.
Conversely every Option field was required-present although
serde reads an absent Option as None, so valid minimal
Thread/Turn/TurnError wires were rejected. All now strict
serde-form semantics in
codex_thread_data_realtime_mappers.ml: duplicate-known
checks on every struct, absent-Option-is-None, strict
string/bool/i64/u64/u32 shape validators,
session_source_of_json_result (serde(other) Unknown only
for unknown strings and unknown single-key objects),
ThreadStatus/TurnStatus/TurnItemsView/ThreadHistoryMode
spelling validation, non-empty ReasoningEffort, nested
section/gitInfo/environment validation, ThreadItem
envelope validation (known type tag, startedAtMs/
completedAtMs, round-79 payload shapes delegated),
misalignment steer message required, CodexErrorInfo
string-or-object Other fallback, empty-path and
double-option result decoders with three-state semantics,
and new realtime params/entry/response decoders (u64
positions, u32 limit, order/coverage spellings, realtime
item envelope with round-81 content codec delegated).
Controls pin upstream defaults and degradations: no
deny_unknown_fields on these structs (unknown and
duplicate-unknown fields ignored, ThreadExtra contents
ignored), Option fields absent or null are None, serde
defaults fill (environments, section, sectionEnteredAt,
projectId, historyMode legacy, itemsView full,
additionalDetails, misalignment), SessionSource serde(other)
degradation, ThreadSource feature passthrough,
ReasoningEffort custom strings, CodexErrorInfo Other
strings/objects, and LegacyAppPathString relative cwd
spellings preserved. Registered divergences, not probed as
upstream-accept: ThreadItem payload variants beyond the
round-79 codec shapes are carried verbatim beyond the
envelope, CodexErrorInfo known-variant object contents are
carried verbatim, u64 fields above i64::MAX are rejected
(int64 representation), and realtime entry
observed/event/session fields are not on the wire (observed
taken from the item, event/session None). Fail-open cluster
closed: forged thread source/status provenance, duplicate
thread/turn wires, unvalidated realtime-history shapes and
serde-helper state confusion on the main decode path. ococ
overlap registered only; nothing reused.

Selftest round 82: TMPDIR=~/workspace/.tmp-cache/protocol82
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol82/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,552 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,524 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,536 ok / 15 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks;
one pre-existing compat fixture lacked the required
userMessage content and was corrected).
Remaining primary body occurrences 0 (unchanged).

Round 83 (guardian/elicitation/patch-apply negative probes;
primary occurrence census complete, remaining 0): 26
adversarial probes in
codex_guardian_elicitation_patch_negative_probes.ml over the
round-53 strict event decoders (approvals.rs
ElicitationRequestEvent, ElicitationAbandonedEvent,
GuardianAssessmentEvent, GuardianAssessmentAction,
ElicitationRequest; protocol.rs PatchApplyBegin/Updated/End,
FileChange), each triggered valid and adversarial through the
event_msg main decode path, plus the
guardian_elicitation_patch_gate sub-path re-exported from the
binary protocol entry; wiring registry 13 points, every
registered point has a caller. Rounds 75-82 closed the
envelope, v2 payload, app-server wire, exec/policy/MCP wire,
item/plugin wire, thread/turn wire, absent-wire and
thread-data/realtime surfaces, but these decoders were only
exercised by positive pins, so a forged wire was honoured.
First run: 3,562 ok / 19 FAIL (17 probes of the then-27 plus
count pin and gate; the type-tag probe was then folded into
the duplicate-status probe for 26), all real deviations
verified against upstream approvals.rs and protocol.rs:
duplicate known fields read first-wins although serde derive
rejects them (guardian status approved+denied, patch
auto_approved/success, elicitation server_name/id, action /
request / file-change / registered-path variant fields, the
event type tag), the guardian execve cwd accepted a relative
spelling although AbsolutePathBuf rejects it without a
deserialization base, the write_stdin cwd degraded a
malformed PathUri to the root path, a forged model_context
(serde(skip) upstream) was carried in extra and re-emitted
as provenance, and duplicate paths in the changes HashMap
were kept verbatim instead of last-wins. Conversely the
guardian mcp_tool_call connector options and
request_permissions reason were required-present although
serde reads an absent Option as None. All now strict
serde-form semantics: duplicate-known checks on the six event
structs (model_context excluded as skip), elicitation request
and guardian action variants, FileChange variants and
RegisteredPath; execve cwd absolute-spelling check;
write_stdin cwd strict PathUri parse; model_context dropped
from extra; changes HashMap last-wins dedupe in both total
and strict forms; absent-Option-is-None for connector
options and reason. Controls pin upstream defaults and
degradations: no deny_unknown_fields on these structs
(unknown and duplicate-unknown fields ignored, variant-foreign
fields dropped, model_context ignored), Option fields absent
or null are None, serde defaults fill (guardian
turn_id/started_at_ms, patch turn_id and end changes),
GuardianReviewReason serde(other) Unknown, NetworkApproval
Protocol aliases https_connect/http-connect, HashMap
duplicate paths last-wins. Registered divergence, not probed
as upstream-accept: AbsolutePathBuf wires are validated as
absolute spellings without resolving a deserialization base.
Fail-open cluster closed: forged guardian approval status,
patch auto-approval/success and elicitation provenance via
duplicate fields, relative execve cwd, malformed write_stdin
cwd and re-emitted model_context on the main decode path.
ococ overlap registered only; nothing reused.

Selftest round 83: TMPDIR=~/workspace/.tmp-cache/protocol83
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol83/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,580 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,552 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,562 ok / 19 FAIL, exactly the
deviations above; toolchain layer dropped in a runtime
restart after the first run and was restored from the
~/workspace/occx-toolchain/debs cache, runs CPU-starved by
concurrent tracks). Remaining primary body occurrences 0
(unchanged).

Round 84 (internal TurnItem wire negative probes; primary
occurrence census complete, remaining 0): 26 adversarial
probes in codex_turn_item_negative_probes.ml over the
items.rs TurnItem arms not closed by rounds 72-73
(CommandExecution, DynamicToolCall, CollabAgentToolCall,
SubAgentActivity, WebSearch, ImageView, ImageGeneration,
Entered/ExitedReviewMode, Plan, Reasoning,
ContextCompaction; decoders in Codex_items, ParsedCommand in
Codex_approvals, WebSearchAction in Codex_models,
CollabAgentRef/AgentStatus/Duration in
Codex_event_payloads), each triggered valid and adversarial
through the event_msg item_completed main decode path, plus
the turn_item_gate sub-path re-exported from the binary
protocol entry; wiring registry 13 points, every registered
point has a caller. First run: 3,585 ok / 23 FAIL (22 probes
plus gate), all real fail-open deviations verified against
upstream items.rs / thread_id.rs / agent_path.rs /
path-uri: these arms were total decoders fabricating empty
identity, degrading status/tool/kind to in_progress /
spawn_agent / started, dropping malformed parsed_cmd and
content_items elements, reading duplicate known fields
first-wins although serde derive rejects them, degrading a
malformed cwd/path PathUri to the root path, accepting any
string for ThreadId (upstream UUID) and AgentPath
(upstream /root segments), clearing wrong-typed
success/error/duration/exit_code to None, and falling back
to the default empty review for a malformed review_output.
All now strict serde-form semantics: duplicate-known checks,
required fields with closed enums, strict PathUri cwd/path,
strict parsed_cmd/content_items elements (incl. duplicate
fields inside ParsedCommand), i32 exit_code, strict
Duration, UUID ThreadIds (incl. CollabAgentRef and
agents_states HashMap keys, duplicate keys last-wins),
validated AgentPath, absolute-spelling saved_path, strict
review_output. No fail-closed deviation found: absent
Options (incl. SubAgentActivity model/reasoning_effort and
ExitedReviewMode review_output without serde(default)) and
serde defaults (collab receiver lists/agents_states,
reasoning raw_content) already read as upstream. Controls
pin upstream defaults and degradations: no
deny_unknown_fields (unknown and duplicate-unknown fields
ignored, serde(skip) sandbox_type /
executor_environment_id / model_context ignored and never
re-emitted), Option absent or null is None, WebSearchAction
serde(other) Other for unknown tags, dynamic arguments an
opaque Value (null included), agents_states duplicate keys
last-wins. Three pre-existing fixtures that relied on the
lenient forms were corrected to upstream-valid wires
(collab receiver/status thread ids to UUIDs, a
CommandExecution cwd to file:///tmp). Registered
divergences, not probed as upstream-accept: AbsolutePathBuf
saved_path validated as an absolute spelling without a
deserialization base, u64 duration secs above i64::MAX
rejected (int64 representation). Fail-open cluster closed:
forged command/dynamic/collab status and provenance,
duplicate-field provenance, malformed cwd, non-UUID thread
ids and forged agent paths on the main decode path. ococ
overlap registered only; nothing reused.

Selftest round 84: TMPDIR=~/workspace/.tmp-cache/protocol84
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol84/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe (run with TMPDIR under the same
cache; the /tmp tmpfs was full); full protocol selfcheck:
3,608 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,580 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,585 ok / 23 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 85 (compaction resume-metadata negative probes;
primary occurrence census complete, remaining 0): 26
adversarial probes in
codex_compaction_resume_negative_probes.ml over the
history/src/compaction_resume_metadata.rs surface
(CompactionResumeMetadata, SpawnEnvironmentGrant,
DynamicToolsSnapshot, PreviousTurnSettings, nested
TurnAttribution and DynamicToolSpec; typed decoder in
Codex_history), each triggered valid and adversarial
through the compacted rollout item main decode path,
plus the compaction_resume_gate sub-path re-exported
from the binary protocol entry; wiring registry 8
points, every registered point has a caller. First run:
3,613 ok / 23 FAIL (22 probes plus gate), all real
fail-open deviations verified against upstream
compaction_resume_metadata.rs / turn_input.rs /
protocol.rs: round 62 closed the compacted envelope but
only checked resume_metadata was an object and the typed
decoder was total, fabricating empty thread identity for
a forged spawn-environment grant or dynamic-tool
catalog, dropping malformed catalog elements and
rejected-audio ids, degrading a forged
multi_agent_version / cyber_access_program to None,
reading duplicate known fields first-wins although serde
derive rejects them, fabricating required Option fields
(multi_agent_version, last_started_turn_id,
previous_turn_settings, comp_hash, realtime_active) as
None when absent, accepting any string for the grant /
snapshot ThreadId (upstream UUID), and clearing a
negative next_item_ordinal (u64 upstream). All now
strict serde-form semantics: validators in
Codex_protocol_types wired into the compacted main path
and the history strict decoder (typed-payload path
switched to it), duplicate-known checks, required
Options present-but-nullable, closed enums, UUID thread
ids, strict grant environment_ids / snapshot tools /
turn attribution, u64 next_item_ordinal, i64
observation clock. Controls pin upstream defaults and
degradations: no deny_unknown_fields (unknown and
duplicate-unknown fields ignored), serde defaults fill
(next_item_ordinal, rejected_audio_file_ids,
spawn_environment_grant, dynamic_tools,
observation_clock_floor_ms, turn_attribution,
cyber_access_program absent-or-null is None),
rejected_audio_file_ids BTreeSet dedupe/sort (null is
an error, not a default). Three pre-existing fixtures
that relied on the lenient forms were corrected to
upstream-valid wires (resume_metadata required fields
added, dynamic-tools checkpoint owners to UUIDs).
Registered divergence, not probed as upstream-accept:
u64 next_item_ordinal above i64::MAX rejected (int64
representation). Fail-open cluster closed: forged spawn
grant, dynamic-tool catalog and previous-turn settings
provenance on the compacted resume path. ococ overlap
registered only; nothing reused.

Selftest round 85: TMPDIR=~/workspace/.tmp-cache/protocol85
dune build -j 2 --build-dir ~/workspace/.tmp-cache/
protocol85/build ./occx/lib/protocol/
codex_protocol_selfcheck.exe; full protocol selfcheck:
3,636 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,608 pre-round total: 26 probes + count pin + binary-entry
gate; first pre-fix run 3,613 ok / 23 FAIL, exactly the
deviations above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Round 86 (managed MCP policy wire negative probes;
primary occurrence census complete, remaining 0): 26
adversarial probes in codex_mcp_policy_negative_probes.ml
over the protocol/src/mcp_policy.rs surface
(McpServerIdentity, McpServerValueMatcher,
McpServerCommandMatcher, McpServerRequirement,
PluginMcpRequirements; decoders in
Codex_protocol_config_mcp_policy_surface), each triggered
valid and adversarial through the requirement / plugin /
environment policy decode paths, plus the mcp_policy_gate
sub-path re-exported from the binary protocol entry;
wiring registry 7 points, every registered point has a
caller. First run: 3,647 ok / 17 FAIL (16 probes plus
gate), all real fail-open deviations verified against
upstream mcp_policy.rs: round 27 transcribed these
decoders but only exercised them with positive pins, so
duplicate known fields read first-wins although serde
derive rejects them (requirement identity, matcher tag
and value/expression, command-matcher executable and
args, plugin mcp_servers, environment servers/plugins),
duplicate command/url matcher identities were accepted
first-wins although the untagged raw identity and its
deny_unknown_fields wrappers reject them, a duplicated
foreign key in the untagged identity wrongly honoured
the first command instead of falling through to the url
variant, and a non-object environment policy fabricated
the empty default policy. All now strict serde-form
semantics: duplicate-known checks on the matcher,
command matcher, requirement, plugin and environment
structs, untagged identity variant trial requiring its
own field exactly once as a string (foreign keys,
duplicated or not, ignored by the succeeding variant),
matcher wrappers succeeding only as the sole field
occurring once, and non-object environment policy
rejected. Controls pin upstream defaults and
degradations: untagged Command-before-Url order (both
string keys decode as Command, a wrong-typed or
matcher-shaped command falls through to a string url),
no deny_unknown_fields on the identity, requirement or
plugin structs (unknown and duplicate-unknown fields
ignored), BTreeMap duplicate server keys last-wins and
sorted, required Option mcp_servers may be null.
Registered divergence, not probed as upstream-accept:
EnvironmentMcpPolicy has no serde derive upstream
(in-process owner policy), so its occx JSON form is
pinned to the same strict serde-form rules as the
requirement tree it carries. Fail-open cluster closed:
forged managed MCP server/plugin restrictions via
duplicate fields and fabricated empty environment policy
on the decode path. ococ overlap registered only;
nothing reused.

Selftest round 86: TMPDIR=~/workspace/.tmp-cache/
r86-protocol dune build -j 2 --build-dir
~/workspace/.tmp-cache/r86-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe; full
protocol selfcheck: 3,664 ok, 0 FAIL, "all self-checks
passed" (+28 over the 3,636 pre-round total: 26 probes +
count pin + binary-entry gate; first pre-fix run 3,647
ok / 17 FAIL, exactly the deviations above, runs
CPU-starved by concurrent tracks). Remaining primary
body occurrences 0 (unchanged).

Unit-test surface expansion (protocol crate census +
absent-wire small surfaces; primary occurrence census
complete, remaining 0): name-by-name re-extraction from
upstream 52baeae codex-rs/protocol gives 399 upstream
unit-test cases (398 test + 1 tokio test, no
test_case/rstest/proptest expansions in this crate, so
no macro-expansion exclusion); the registry holds
399/399, all Already_pinned, 0 Registered_semantics,
0 missing, 0 duplicates, 0 excluded (the fix-round-16
subset was 109).  Expansion therefore registers
assertion depth outside the denominator: 26 adversarial
probes in
codex_network_policy_absent_wire_negative_probes.ml over
protocol-crate files with zero upstream unit tests
(network_policy.rs NetworkPolicyDecisionPayload,
memory_version.rs, guardian_transcript.rs,
mcp_approval_meta.rs, budget_units.rs, hooks.rs
constant), each triggered valid and adversarial through
the strict decode / is_ask_from_decider main path, plus
the network_policy_absent_wire_gate sub-path
re-exported from the binary protocol entry; wiring
registry 8 points, every registered point has a caller.
The payload was an untyped decision-string/raw pair and
is_ask_from_decider string-compared the raw wire, so a
forged duplicate-field ask+decider provenance was
honoured, unknown decision/source/protocol variants,
absent required Options, wrong-typed host/reason and
out-of-u16 ports degraded silently, the small closed
enums had no wire codec, privileged mcp-approval meta
keys were missing, and MAX_MCP_HOOK_CONTEXT_TOKENS was
2000 against upstream 10000.  All now strict serde-form
semantics: typed decision/source/protocol enums (https
aliases kept), required-but-nullable host/reason/port
with u16 port, duplicate-known rejection, closed
memory-version/transcript-format/cancellation-reason
codecs with upstream defaults, verbatim meta keys,
10000 ceiling.  Controls pin upstream defaults and
degradations: no deny_unknown_fields (unknown and
duplicate-unknown fields ignored), protocol absent or
null is None, budget invalid/overflow charges leave
the sum intact and small charges after a large one are
not dropped.  Fail-open cluster closed: forged
ask-from-decider network provenance on the main path.
ococ overlap registered only (JSON value model already
in OCOC-OVERLAP.md); nothing reused.  Long-tail
truncation registered: per-case assertion depth inside
the 399 remains the depth tail; no denominator change,
no cross-track sum.

Selftest (unit-test-surface expansion): TMPDIR=
~/workspace/.tmp-cache/protocol-unit dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-unit/build
./occx/lib/protocol/codex_protocol_selfcheck.exe; full
protocol selfcheck: 3,730 ok, 0 FAIL, "all self-checks
passed" (+28 for this cluster: 26 probes + count pin +
binary-entry gate; the run tree also carried the
concurrent unit-transcription +38 over the round-86
3,664 total, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 2 (protocol line, denominator
399 unchanged): name-by-name cross-check of the 399
registry against semantics/probes modules found 51
cases pinned by no module by name -- error_tests.rs
33, exec_output_tests.rs 6 of 8 (2 were round 1),
request_user_input_tests.rs 2,
permission_profile_intersection_tests.rs 10.  All 51
are transcribed in
codex_error_intersection_unit_transcription_probes.ml
(1,200 lines) with lion four-way classification: pure
semantics (error wording/retry tables, exec-output
legacy decoding, request-user-input wire defaults,
first five intersection cases), mock IO
(to_error_event http source as display+status;
intersection symlink/resume/slash-tmp cases against
real temp dirs/symlinks on Linux), blocked 1
(macos_system_path_aliases_*, cfg target_os=macos
seatbelt alias, registered not fake-converted),
implementation detail 1
(codex_err_debug_preserves_legacy_shape, pinned
verbatim).  50 cases run in the selfcheck; no
assertion weakened.  First run: error/exec/request
41/41 pass; intersection 2/9 pass, 7 FAIL frozen as
one fail-open cluster -- the Aux intersection engine
was a simplified lexical form: optional-write and
invalid deny-glob shapes accepted, explicit "/" read
counted as full-disk read, symlinked write grants
kept literal (escape through readable/writable
symlinks, internal alias not canonicalized), skipped
gitdir read dropped, shared :slash_tmp grant and its
temp-provenance boundary dropped, metadata link
targets writable after resume.  Fixes in production
bodies only: Aux.has_root_access is Special-Root-only
and has_denied_read_restrictions excludes inherited
boundaries, has_write_narrowing_entries follows the
upstream entry-shape table;
Aux.intersect_permission_profiles now transcribes
permission_profile_intersection.rs (normalize to
physical paths, symlinked-restriction rejection,
metadata-link literal reads, optional non-metadata
rejection, invalid-glob rejection via the strict
deny matcher, :tmpdir common-temp rule, shared
:slash_tmp physical binding with provenance
boundaries, metadata-source collection, per-path
effective-access intersection with optional-metadata
skip entries); Policy.can_write_local_path_with_cwd
inherited arm now applies the protected-targets fold
over the enforcement roots before is_path_writable
(a dropped project's link target was writable).
After fixes: round-2 checks 50/50.  ococ overlap
registered only; nothing reused.  Remaining depth
tail: per-case assertion depth inside the already
named 348, plus the 1 macOS-blocked case awaiting a
native host; no denominator change, no cross-track
sum.

Selftest (unit-test round 2): TMPDIR=
~/workspace/.tmp-cache/protocol-unit2 dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-unit2/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol
selfcheck: 3,783 ok, 0 FAIL, "all self-checks passed"
(+53 over the 3,730 pre-round total: 50 transcribed
cases + 3 count pins; runs CPU-starved by concurrent
tracks, /tmp filled by other tracks mid-round so
scratch follows TMPDIR).  Remaining primary body
occurrences 0 (unchanged).

Unit-test surface round 3 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the largest
remaining named cluster, protocol/src/protocol.rs (64
cases).  Every upstream assertion was re-read against the
Dec-24 byte-surface pins; the sub-assertions and adversarial
variants they did not cover are transcribed in
codex_protocol_event_unit_depth_probes.ml (20 checks, lion
four-way: pure semantics 20, mock IO 0, blocked 0 in this
cluster, implementation detail 1 -- misalignment Debug
redaction pinned through its observable serialized form).
Fail-open probes: forged granular approval flags
(duplicate/wrong-typed/missing-required never widen
approvals), forged review decisions (unknown variant,
multi-key object, wrong-typed rejection), session-source
restriction guessing (trim+case-fold then exact match only;
suffixed names guess no product), sandbox-policy wire
downgrades (unknown type/network spelling, relative
writable root), misalignment details smuggled on the wire
(dropped, never re-serialized), duplicate known fields on
task_started/session-meta/turn-context/item_started wires,
canonical+legacy dynamic_tools mixing, invalid base64
chunk and unknown stream, unknown mcp-startup state/reason,
unknown realtime voice/version (None, never a guessed
default), preview precedence text>image>audio with empty
lists previewing nothing, token-usage append accumulation.
First run: 3,805 ok / 2 FAIL, both pins mis-stated against
upstream production semantics, frozen and corrected to
upstream (not weakened): restriction product trims before
exact match, and unknown codex_error_info decodes as Other
via serde(other) in codex_error_info.rs and still affects
turn status.  One real production gap found and fixed:
typed TokenUsageInfo::fill_to_context_window /
full_context_window were registered Present_exact but only
the residual JSON form existed; both now live in
Codex_protocol_types with the upstream state transitions
(total reset to window, last = clamped delta, reasoning
flag cleared) and are pinned.  Wiring registry 16 points,
every registered point has a caller, plus the
protocol_event_depth_gate sub-path re-exported from the
binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 284 named cases
(348 - 64), plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 3): TMPDIR=
~/workspace/.tmp-cache/protocol-unit3 dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-unit3/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 3,807
ok, 0 FAIL, "all self-checks passed" (+24 over the 3,783
pre-round total: 20 depth probes + 3 count pins + 1
binary-entry gate; first run 3,805 ok / 2 FAIL as above,
runs CPU-starved by concurrent tracks).  Remaining primary
body occurrences 0 (unchanged).

Unit-test surface round 4 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the next
largest remaining named cluster, protocol/src/models.rs
(63 cases).  Every upstream assertion was re-read against
the Dec-24 byte-surface pins; the sub-assertions and
adversarial variants they did not cover are transcribed in
codex_model_unit_depth_probes.ml (17 checks, lion four-way:
pure semantics 17, mock IO 0 -- the tempdir cases pin only
the legacy-policy projection, blocked 0 in this cluster,
implementation detail 0).  Fail-open probes: forged
permission profiles (unknown type/access spellings,
duplicate type managed-then-disabled, relative-path grants,
zero/fractional/string glob depth, legacy-shape widening
with unknown fields or a string enabled), additional-
permission overlays (present-but-empty file_system is not
empty, wrong-typed network enabled and duplicated overlay
fields error, unknown extra fields ignored as upstream),
sandbox-permission near-miss spellings error instead of
guessing an escalation, MCP metadata exactness
(encryptedContent only boolean true, imageDetail only exact
lowercase variants, otherwise plain text / default high),
malformed known response items error rather than degrading
to Other (only an unknown tag is Other), compaction alias
re-serializes canonically, context compaction missing
payload is None, unknown web-search action is Other.
First run: 3,826 ok / 2 FAIL, frozen as two clusters, both
real production gaps fixed in production bodies only:
base-instructions provenance took a duplicated model field
first-wins (now duplicate-field error in
Codex_models.base_instructions_of_json), and MCP media
blocks with a wrong-typed mime, both mime spellings at
once, or duplicated data/text fields still became media
items (now the block decode fails in
Codex_executed_tool_calls_metadata.from_content_block and
degrades to inert JSON text, upstream McpContent/McpMedia
derive semantics; missing/null mime still falls back to
application/octet-stream and the mime_type alias counts).
Wiring registry 14 points, every registered point has a
caller, plus the model_depth_gate sub-path re-exported from
the binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 221 named cases
(284 - 63), plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 4): TMPDIR=
~/workspace/.tmp-cache/protocol-unit4 dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-unit4/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 3,828
ok, 0 FAIL, "all self-checks passed" (+21 over the 3,807
pre-round total: 17 depth probes + 3 count pins + 1
binary-entry gate; first run 3,826 ok / 2 FAIL as above,
runs CPU-starved by concurrent tracks).  Remaining primary
body occurrences 0 (unchanged).

Unit-test surface round 5 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the next
largest remaining named cluster,
protocol/src/permissions_tests.rs (55 cases).  Every
upstream assertion was re-read against the Dec-24
byte-surface pins; the sub-assertions and adversarial
variants they did not cover are transcribed in
codex_permissions_unit_depth_probes.ml (19 checks, lion
four-way: pure semantics 18, mock IO 1 -- gitdir-pointer
relative/CRLF/dangling variants against real temp dirs,
blocked 0 in this cluster, implementation detail 0).
Fail-open probes: forged entry/policy wires (duplicate
access deny-then-write, duplicate kind
restricted-then-unrestricted, near-miss access/kind
spellings, wrong-typed entries and glob depth, legacy
none alias is deny), inherited-metadata boundaries
smuggled as write/skip/non-metadata entries,
same-specificity precedence in every entry order,
sibling-prefix and dotdot candidates, encoded URI escapes
with POSIX case sensitivity, slash_tmp/tmpdir/minimal
scope, invalid deny globs under both behaviors, metadata
protection scope (an explicit .git rule unprotects only
.git), the read/write narrowing asymmetry for unknown
specials, additional roots never reopening a deny, scoped
materialization escapes clearing all grants, deny
preservation across policy kinds, and unrepresentable
denies needing direct enforcement.  First run: 3,849 ok /
2 FAIL, frozen as two clusters.  One pin was mis-stated
against upstream production semantics and corrected to
upstream (not weakened): include_platform_defaults gates
on can_read, which a minimal write entry also satisfies;
only minimal deny does not.  One real production gap found
and fixed in the production body only: glob_pattern_valid
in Codex_protocol_auxiliary_types accepted a misplaced
recursive wildcard ("**a", "a**", "a**b", "***") as a
component star, so such a deny glob silently matched
narrowly instead of failing closed; globset requires **
to be one whole path component, and validity now rejects
any star run that is not exactly that (glob matching
itself is unchanged).  Wiring registry 17 points, every
registered point has a caller, plus the
permissions_depth_gate sub-path re-exported from the
binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 166 named cases
(221 - 55), plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 5): TMPDIR=
~/workspace/.tmp-cache/protocol-unit5 dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-unit5/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 3,851
ok, 0 FAIL, "all self-checks passed" (+23 over the 3,828
pre-round total: 19 depth probes + 3 count pins + 1
binary-entry gate; first run 3,849 ok / 2 FAIL as above,
runs CPU-starved by concurrent tracks).  Remaining
primary body occurrences 0 (unchanged).

Unit-test surface round 6 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the next
largest remaining named cluster,
protocol/src/openai_models.rs (42 cases).  Every upstream
assertion was re-read against the Dec-24 byte-surface pins;
the sub-assertions and adversarial variants they did not
cover are transcribed in
codex_openai_model_unit_depth_probes.ml (18 checks, lion
four-way: pure semantics 17, mock IO 0, blocked 0 in this
cluster, implementation detail 1 -- CodexCachedStr pointer
sharing, observable text identity already pinned).
Fail-open probes: forged shell/selector spellings,
wrong-typed and duplicated model_messages sections and
interiors (approval/permission templates, tool messages,
token-budget/guardian-v2/confirmation/plugin siblings),
the request_permissions alias pair, persistent-budget
u32/required-field bounds, access-program and guardian
interiors (unknown strings degrade as upstream, wrong
types error), legacy base_instructions type confusion,
retirement_at calendar validity, context-window
saturating arithmetic, service-tier exact matching.
First run: 3,862 ok / 11 FAIL, frozen as eleven clusters,
all real production gaps fixed in production bodies only:
new codex_model_catalog_wire_validation.ml strict
serde-shape validator for the model_messages tree,
access programs and guardian policy wired into
model_info/model_preset validation (unknown fields still
preserved, intelligent_ui_instructions stays
DefaultOnError); legacy base_instructions wrong type now
errors even with a canonical template; retirement_at
rejects non-calendar dates (Feb 30, Apr 31, non-leap
Feb 29); usable_context_window saturates instead of
wrapping.  One pin was mis-stated against upstream
semantics and corrected (not weakened): guardian scope
modes are Option, so an explicit null is None.  Wiring
registry 12 points, every registered point has a caller,
plus the openai_model_depth_gate sub-path re-exported
from the binary protocol entry.  ococ overlap registered
only; nothing reused.  Remaining depth tail: 124 named
cases (166 - 42), plus the 1 macOS-blocked case from
round 2 awaiting a native host; no denominator change,
no cross-track sum.

Selftest (unit-test round 6): TMPDIR=
~/workspace/.tmp-cache/ut6-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut6-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
3,873 ok, 0 FAIL, "all self-checks passed" (+22 over the
3,851 pre-round total: 18 depth probes + 3 count pins +
1 binary-entry gate; first run 3,862 ok / 11 FAIL and
second run 3,872 ok / 1 FAIL as above, runs CPU-starved
by concurrent tracks).  Remaining primary body
occurrences 0 (unchanged).

Unit-test surface round 7 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the next
named clusters, sanitized_git_url_tests.rs (22),
config_types.rs tests (8), agent_path.rs tests (5),
response_item_id_tests.rs (5), account.rs tests (5),
shell_environment tests (3 + 3 platform arms),
request_country_tests.rs (2) and approvals.rs tests (2):
55 cases transcribed in
codex_credential_config_unit_depth_probes.ml (24 checks,
lion four-way: pure semantics 22, mock IO 1 -- command
scrubber against a real child environment, blocked 0 in
these clusters (Windows shell-environment arms run
through the platform parameter), implementation detail 1
-- ResponseItemId equality by wire string).  Fail-open
probes: credential authority confusion (empty/multiple
userinfo, host smuggling, scheme-relative input, port
and IPv6 forgery, helper command payloads incl. Unicode
whitespace, local-path remotes), strict serde wires
(duplicate known fields, wrong-typed options, double-
option mask collapse), profile-name traversal, agent-path
reserved segments, allocation provenance forgery, plan
alias/case degradation, environment scrubbing order,
request-country normalization, guardian/exec-approval
decision forgery.  First run: 3,893 ok / 8 FAIL, frozen
as eight clusters; one pin was mis-stated against
upstream semantics and corrected (a generation suffix
attaches only to a bare reservation), the rest were real
production gaps fixed in production bodies only:
sanitize_git_url now rejects overflowing ports, forged
IPv6 brackets, Unicode-whitespace helper payloads and
scheme-relative credential smuggling, keeps ssh git with
an empty password, strips file credentials to an empty
host, and preserves local-path remotes; duplicate known
fields error in collaboration-mode and web-search tool
config wires (location via a new strict result codec);
the CollaborationModeMask wire codec, typed
exec_approval_starts_command and create_env_from_vars
platform arm were missing and are transcribed;
ResponseItemId allocation rejects negative u64 numbers,
wrong-typed prefix/suffix and duplicate fields, and the
msg_input_ boundary strips exactly.  Wiring registry 17
points, every registered point has a caller, plus the
credential_config_depth_gate sub-path re-exported from
the binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 69 named cases
(124 - 55: executed_tool_calls 16, target_tests 10,
items 5, target_approved_materialization 4,
item_metadata 4, local_aliases 3, guardian 3, mcp 3,
session_id 2, reasoning_effort 2, catalog_selection 2,
access_programs 2, configuration_update 2, exec_output
depth 2, and nine single-case files), plus the 1
macOS-blocked case from round 2 awaiting a native host;
no denominator change, no cross-track sum.

Selftest (unit-test round 7): TMPDIR=
~/workspace/.tmp-cache/ut7-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut7-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
3,901 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,873 pre-round total: 24 depth probes + 3 count pins +
1 binary-entry gate; first run 3,893 ok / 8 FAIL and
second run 3,900 ok / 1 FAIL as above, runs CPU-starved
by concurrent tracks).  Remaining primary body
occurrences 0 (unchanged).

Unit-test surface round 8 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the next
named clusters, models/executed_tool_calls_tests.rs (16),
permissions/target_tests.rs (10),
permissions/target_approved_materialization_tests.rs (4),
models/item_metadata_tests.rs (4), items.rs tests (5),
permissions/local_aliases_tests.rs (3),
openai_models/guardian_tests.rs (3) and mcp.rs tests (3):
48 cases transcribed in
codex_executed_target_unit_depth_probes.ml (26 checks,
lion four-way: pure semantics 24, mock IO 2 -- local-alias
symlink/case arms against real temp dirs, blocked 0 in
these clusters, implementation detail 0).  Fail-open
probes: forged executed-tool-call wires (duplicate,
missing and wrong-typed name/arguments, host-only
evidence smuggled back in, truncation-marker variants),
result-metadata comparison by raw value and call binding,
source-snapshot bounds, projected-result eligibility,
zero-budget completeness clearing, deny-matcher escapes
(encoded separators, dot segments, literal brackets),
managed-deny carveouts, malformed-denial and tmpdir
metadata fail-closed arms, full-disk-read conventions,
home-relative materialization, approved-command denial
preservation and decline arms, other-volume grants,
malformed content kinds/token counts that degrade without
replaying, sleep-extension wire strictness, audio order,
plugin-path drive components, hook-prompt XML forgery,
guardian scope confusion, node-repl namespace spoofing,
client-only MCP extension leakage and MCP resource wire
strictness.  First run: 3,924 ok / 7 FAIL, frozen as
seven clusters.  Four pins were mis-stated against
upstream production semantics and corrected to upstream
(not weakened): annotated text blocks project with the
annotation dropped; the managed-deny validator checks
raw concrete grants only and does not expand symbolic
entries; an unclosed glob class is a literal bracket
(allow_unclosed_class) and a tmpdir denial with reported
empty temporary directories builds an inert matcher; a
drive-like path component is unsafe anywhere.  The rest
were real production gaps fixed in production bodies
only: new strict executed_tool_call_of_json_result codecs
in Codex_executed_tool_calls_metadata and Codex_models
(required name/arguments, duplicate known fields error,
host-only fields ignored however forged); result-metadata
JSON equality is serde_json::Value equality (key order
insensitive, number spelling exact, so 1 and 1.0 differ);
hook-prompt XML parsing rejects raw markup, bare
ampersands and unknown entities and decodes numeric
character references as UTF-8; mcp_resource_from_mcp_value
is strict serde (duplicate known fields and the
mimeType/mime_type alias pair error, wrong-typed
optionals error, a non-number size errors while an
out-of-i64 number degrades to None).  Wiring registry 23
points, every registered point has a caller, plus the
executed_target_depth_gate sub-path re-exported from the
binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 21 named cases
(69 - 48: session_id 2, reasoning_effort 2,
catalog_selection 2, access_programs 2,
configuration_update 2, exec_output depth 2, and nine
single-case files), plus the 1 macOS-blocked case from
round 2 awaiting a native host; no denominator change,
no cross-track sum.

Selftest (unit-test round 8): TMPDIR=
~/workspace/.tmp-cache/ut8-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut8-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
3,931 ok, 0 FAIL, "all self-checks passed" (+30 over the
3,901 pre-round total: 26 depth probes + 3 count pins +
1 binary-entry gate; first run 3,924 ok / 7 FAIL as
above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 9 (protocol line, denominator 399
unchanged): assertion-depth re-verification of the
remaining depth tail, session_id.rs (2),
reasoning_effort_tests.rs (2), catalog_selection_tests.rs
(2), access_programs_tests.rs (2),
configuration_update_tests.rs (2), the exec_output depth
pair (smart-decoding improvement and pure Latin-1), and
the nine single-case files (thread_id, auth plan aliases,
capabilities, context_window_id, conversation start
params, memento_v2, plugins, permission profile snapshot,
realtime frame): 21 cases transcribed in
codex_remaining_tail_unit_depth_probes.ml (21 checks, lion
four-way: pure semantics 21, mock IO 0, blocked 0 in these
clusters, implementation detail 0; the conversation-start
Debug redaction is pinned through its observable rendered
form).  The negative-probe expansion (strict serde /
absent-wire) is folded into these checks: absent, null,
duplicated and wrong-typed known fields across the
access-program, configuration-update, capability-root,
context-window, realtime-frame and sparse tools/plugins
wires.  First run: 3,950 ok / 6 FAIL, frozen as six
clusters.  One pin was mis-stated against upstream
semantics and corrected (not weakened): explicit null
memento sections are None and omitted on serialize,
unlike an explicit empty object.  The rest were real
production gaps fixed in production bodies only:
normalize_uuid accepted any hyphen placement as an alias
spelling of the same thread/session identity and rejected
the braced and urn:uuid: forms Uuid::parse_str accepts --
now exactly simple/hyphenated/braced/urn, which also
restores braced UUIDv7 context-window parsing; the JSON
residual resolve_reasoning_effort could resolve ultra to
a forged empty effort from a wrong-typed preset;
selected_capability_root_of_json took duplicated
id/location and location-interior fields first-wins;
the string-form profile workspace roots stored raw
spellings instead of the canonical PathUri string, so
host-case/percent/dot spellings compared unequal while
path case must still differ.  Strict direct-deserialize
result codecs were added where only total decoders
existed (model_access_programs_of_json_result:
has_unknown_cyber_programs can never be forged on the
wire; model_messages_of_json_result over the round-6
validator), and the auxiliary find_model /
ensure_reasoning_effort_supported wire forms now carry
the upstream catalog-selection semantics (exact model,
hidden selectable, visible-only suggestions in catalog
order, full advertised-effort error listing) instead of
slug lookup with a divergent error.  Wiring registry 19
points, every registered point has a caller, plus the
remaining_tail_depth_gate sub-path re-exported from the
binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining depth tail: 0 named cases
(21 - 21; the 399-case assertion-depth tail is cleared),
plus the 1 macOS-blocked case from round 2 awaiting a
native host; no denominator change, no cross-track sum.

Selftest (unit-test round 9): TMPDIR=
~/workspace/.tmp-cache/ut9-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut9-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
3,956 ok, 0 FAIL, "all self-checks passed" (+25 over the
3,931 pre-round total: 21 depth probes + 3 count pins +
1 binary-entry gate; first run 3,950 ok / 6 FAIL as
above, runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 10 (protocol line, denominator 399
unchanged): the assertion-depth tail cleared in round 9, so
this round opens the strict-serde / absent-wire surface of
the protocol-crate production files carrying zero upstream
unit tests and not already absent-wire probed (agent_error,
codex_error_info, memory_citation, response_usage,
security_risk, tool_name, guardian_v2, incremental_tools,
mcp_content, parse_command, sandbox, review_format,
num_format): 0 upstream cases transcribed (these files have
none), 24 checks in codex_zero_test_wire_unit_depth_probes.ml
(lion four-way: pure semantics 24, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
unknown error classifications degrading to Other must never
swallow a known variant's malformed payload, duplicated
known fields must never resolve first-wins, forged
guardian/incremental catalog interiors must never fabricate
or clear review policy or tool notices, malformed MCP
resource blocks must never project as valid resources, a
forged security-risk timestamp must never enter the
snapshot, and tool identity must never be forged by
duplication or wrong-typed interiors.  First run: compile
froze on the missing strict codecs, then 3,983 ok / 1 FAIL;
one pin was mis-stated against upstream rendering and
corrected (serde_json renders an f64 score of 2 as 2.0, not
2).  The rest were real production gaps fixed in production
bodies only: CodexErrorInfo struct-variant payloads now
require an object and reject duplicated http_status_code /
turn_kind; SecurityRiskScore sampled_at is chrono RFC 3339
strict (real calendar date, in-range fields and offset,
digit fractions) instead of shape-only; MCP resource_link
(flattened Resource) and resource (untagged ResourceContent,
Text before Blob) interiors are validated instead of any
block projecting as a resource; review body rendering
follows Rust str::lines (empty/trailing-newline bodies add
no line, CR stripped only as CRLF); format_with_separators
handles Int64.min_int.  Strict direct-deserialize result
codecs were added where only total decoders existed
(guardian_v2_model_config_of_json_result and
incremental_tool_messages_of_json_result over the catalog
wire-validation specs, tool_name_of_json_result /
tool_name_to_json / tool_name_compare in the auxiliary
types).  Wiring registry 16 points, every registered point
has a caller, plus the zero_test_wire_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 10): TMPDIR=
~/workspace/.tmp-cache/ut10-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut10-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
3,984 ok, 0 FAIL, "all self-checks passed" (+28 over the
3,956 pre-round total: 24 depth probes + 3 count pins +
1 binary-entry gate; first run 3,983 ok / 1 FAIL as above,
runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 11 (protocol line, denominator 399
unchanged): strict-serde / absent-wire surface of the
remaining zero-upstream-test protocol files not already
absent-wire probed (environment, hooks, mcp_approval_meta,
permissions/windows_glob, plus budget_units depth): 0
upstream cases transcribed (these files have none), 25
checks in codex_environment_hooks_unit_depth_probes.ml
(lion four-way: pure semantics 25, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged hook handler must never fabricate or clear a
blocking onFailure policy, timeout or command; MCP hook
input unrepresentable in TOML (nulls anywhere, u64 above
i64::MAX) must never enter trust hashing; a forged
environment plugin entry must never enable an installation
or flip the flattened _default; unresolved owner authority
(Pending/Failed) must never read as Full Access; a budget
charge must never lower posted spending or swallow small
charges after a large one.  First run: compile froze on
the missing strict codecs, then 4,011 ok / 2 FAIL; both
pins were mis-stated against upstream windows_glob scan
semantics and corrected (the literal prefix runs to the
first glob character, so the root keeps every complete
literal component: C:\Users\**\*.key scans from C:\Users
with suffix **\*.key, not from C:\).  The production gap
was missing codecs, added in codex_protocol_types.ml:
hook handler / matcher group / hook-events strict result
codecs and serializers (internally tagged, alias
command_windows duplicate-checked, unknown fields ignored,
Option nulls accepted, defaulted bool/Vec nulls rejected,
TOML-representability gate on MCP input, skip rules on
serialize), and environment plugins codecs (flattened
BTreeMap beside _default, deny_unknown_fields entries,
serde-skip invalid ids never serialized, sorted entries).
Wiring registry 14 points, every registered point has a
caller, plus the environment_hooks_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; remaining zero-test protocol files
not yet strict-probed: legacy_events, items/display
(strict since round 73), permissions deny_read_validator /
enforcement / path_access / protected_targets; no
denominator change, no cross-track sum.

Selftest (unit-test round 11): TMPDIR=
~/workspace/.tmp-cache/ut11-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut11-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,013 ok, 0 FAIL, "all self-checks passed" (+29 over the
3,984 pre-round total: 25 depth probes + 3 count pins +
1 binary-entry gate; first run 4,011 ok / 2 FAIL as above,
runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 12 (protocol line, denominator 399
unchanged): strict / absent-wire surface of the last
remaining zero-upstream-test protocol files (legacy_events,
permissions/deny_read_validator, permissions/enforcement,
permissions/path_access, permissions/protected_targets): 0
upstream cases transcribed (these files have none), 29
checks in codex_legacy_permissions_unit_depth_probes.ml
(lion four-way: pure semantics 24, mock IO 5 with the
protected-targets filesystem probe injected, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a moderated answer must never lose its wellbeing results
or split into unmoderated events, an unknown-status item
must never fabricate a completion, null MCP result+error
must never fabricate an Err, an equally specific deny must
never lose to a write grant, an invalid required deny glob
must never validate, and a metadata symlink fold must
never leave a Linux-mount root writable through a link
ancestor.  First run: 4,037 ok / 9 FAIL, frozen as eight
clusters (the binary-entry gate shared the unknown-status
root).  All were real production gaps fixed in production
bodies only: the moderated legacy event dropped
promptWellbeingResults under a snake_case always-present
field (now the wire name, omitted when None, display
omitted when null); dynamic/collab/file-change end events
fabricated completions for absent or forged statuses (now
only the upstream terminal spellings emit, collab
interrupted included); MCP end fabricated Err("") from
null result+error; deny_read_validate validated against a
malformed required deny glob when the selected policy had
no readable concrete grant (new
Violation_invalid_required_deny, matching
DenyReadValidator::new erroring before validation); the
callback PathAccessMatcher access_rank was inverted
against the upstream Ord (read < write < deny), letting an
equal-depth write beat a deny; protect_ambient_metadata
checked only the pre-fold read-only subpaths for the
Linux cannot-mount fallback, missing folded exclusions
under symlink ancestors; the Seatbelt spelling walk never
broke at the first self-canonical prefix and never
rejected non-UTF-8 denial entries.  Wiring registry 20
points, every registered point has a caller, plus the
legacy_permissions_depth_gate sub-path re-exported from
the binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining: depth tail 0 named cases, plus
the 1 macOS-blocked case from round 2 awaiting a native
host; the zero-test protocol-file strict-probe surface is
now exhausted (items/display strict since round 73); no
denominator change, no cross-track sum.

Selftest (unit-test round 12): TMPDIR=
~/workspace/.tmp-cache/ut12-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut12-protocol/build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,046 ok, 0 FAIL, "all self-checks passed" (+33 over the
4,013 pre-round total: 29 depth probes + 3 count pins +
1 binary-entry gate; first run 4,037 ok / 9 FAIL as above,
runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 13 (protocol line, denominator 399
unchanged): residual wire/serde strictness cluster after
the zero-test-file surface was exhausted in round 12 --
EngineTiming / InferenceTimingBoundary (protocol.rs),
SecurityRiskScore sampled_at (security_risk.rs), std
Duration serde normalization, plus locking pins for the
already-strict ParsedCommand, MemoryCitation,
ResponseUsageMetadata and GuardianResponseAttribution
codecs: 0 upstream cases transcribed (these types have
none of their own), 25 checks in
codex_residual_wire_strict_unit_depth_probes.ml (lion
four-way: pure semantics 25, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open
probes: a forged EngineTiming must never fabricate
version/complete/boundary/call-count defaults or swallow
an unknown boundary as first-output; a forged
security-risk sampled_at must never enter the rollout
with an impossible calendar date, an out-of-range clock
or no timezone; a Duration must never re-serialize with
unnormalized nanos upstream would have carried; a forged
parsed command / memory citation / usage metadata must
never fabricate required fields.  First run: 4,064 ok /
11 FAIL, frozen as three clusters (the binary-entry gate
shared the EngineTiming root).  All were real production
gaps fixed in production bodies only: engine_timing_of_json
was an always-Ok defaulting decoder (now strict serde
form: required u32 version/numEngineCalls, required bool
complete, required closed boundary enum, snake_case
aliases with canonical+alias duplicate-field errors,
Option<f64> missing-as-None with wrong-type errors,
unknown fields ignored); the security-risk sampled_at
check was a digit-shape prefix test accepting month 13,
Feb 30, hour 99 and a missing timezone (now full chrono
RFC 3339 calendar/clock/timezone validity, leap years
included, on the rollout main path); duration decoding
kept nanos >= 1e9 unnormalized (now Duration::new carry
normalization in both the strict and lax decoders, with
a secs-overflow guard in the strict form; the occx
int64 secs cap below upstream u64 stays a registered
representation bound).  Wiring registry 9 points, every
registered point has a caller, plus the
residual_wire_strict_depth_gate sub-path re-exported from
the binary protocol entry.  ococ overlap registered
only; nothing reused.  Remaining: depth tail 0 named
cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 13): TMPDIR=
~/workspace/.tmp-cache/ut13-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut13-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,075 ok, 0 FAIL, "all self-checks passed" (+29 over the
4,046 pre-round total: 25 depth probes + 3 count pins +
1 binary-entry gate; first run 4,064 ok / 11 FAIL as
above; the OCaml toolchain disappeared mid-round and
was restored from ~/workspace/occx-toolchain cache).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 14 (protocol line, denominator 399
unchanged): MCP wire strictness cluster -- McpInvocation
(protocol.rs), McpAppUi / McpAppDisplayMode (items.rs
camelCase), CallToolResult (mcp.rs camelCase, _meta rename)
and the externally tagged Result<CallToolResult, String>,
plus the rollout persistence policy read path: 0 upstream
cases transcribed (these types have none of their own), 24
checks in codex_mcp_wire_strict_unit_depth_probes.ml (lion
four-way: pure semantics 24, mock IO 0, blocked 0 in this
surface, implementation detail 0).  Fail-open probes: a
forged {"Ok":{}} must never read as a successful empty MCP
result, a wrong-typed isError must never read as success, a
forged invocation must never fabricate an empty server/tool,
an unknown display mode must never default to inline, and
the serializer must never emit snake is_error /
structured_content an upstream camelCase reader would
ignore.  First run: 4,089 ok / 14 FAIL, all in the new
surface, frozen as four clusters.  All were real production
gaps fixed in production bodies only: the round-54 strict
*_result forms existed but the main-path total decoders
stayed always-Ok defaulting (now strict serde form:
required server/tool/resourceUri/content, closed display
mode enum, duplicate and dual-spelling field errors,
Option missing-as-None with wrong-type errors, unknown
fields ignored; the snake CallToolResult spellings stay
readable for internal legacy fixtures); call_tool_result
serialization was snake_case (now upstream camelCase
structuredContent/isError); the persistence policy read
only snake spellings and kept null optionals as Some Null
(now camel-first dual read, null as None, so a wire isError
survives truncation / auth-challenge stripping).  Two older
pins encoding the deviations were corrected to upstream
semantics, not weakened: the persisted auth-challenge pin
now expects camel isError, and the mcp-begin identity pin
now forges a missing server instead of missing arguments
(Option<Value> arguments is missing-as-None under serde
Option semantics; the round-54 required-arguments form was
the same overshoot corrected in round 57).  Wiring registry
7 points, every registered point has a caller, plus the
mcp_wire_strict_depth_gate sub-path re-exported from the
binary protocol entry.  ococ overlap registered only;
nothing reused.  Remaining: depth tail 0 named cases, plus
the 1 macOS-blocked case from round 2 awaiting a native
host; no denominator change, no cross-track sum.

Selftest (unit-test round 14): TMPDIR=
~/workspace/.tmp-cache/ut14-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut14-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,103 ok, 0 FAIL, "all self-checks passed" (+28 over the
4,075 pre-round total: 24 depth probes + 3 count pins +
1 binary-entry gate; first run 4,089 ok / 14 FAIL as above,
second run 4,101 ok / 2 FAIL from the two deviation pins
corrected above; runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 15 (protocol line, denominator 399
unchanged): app-server v2 permission-approval wire
strictness cluster after the depth tail stayed at 0 named
cases -- PermissionsRequestApprovalResponse /
GrantedPermissionProfile / RequestPermissionProfile /
AdditionalPermissionProfile, AdditionalFileSystemPermissions
entries and FileSystemSpecialPath, and the permissions /
command-execution approval params (protocol/v2/
permissions.rs + item.rs): 0 upstream cases transcribed
(these types have none of their own), 24 checks in
codex_permission_approval_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 24, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged grant must never decode with wrong-typed
network.enabled / strictAutoReview dropped to absent,
malformed read/write roots or sandbox entries, or the
serde(skip) inherited_metadata special path a client may
never submit; a forged approval prompt must never degrade
a near-miss humanCommand kind to command, swallow a
malformed network-approval context, execpolicy /
network-policy amendment, available decision or command
action, or fabricate typed identity fields.  First run:
4,114 ok / 17 FAIL, all in the new surface (16 probes +
binary-entry gate), frozen as profile-typing,
special/entry, params-typing and command-nested clusters.
All were real production gaps fixed in production bodies
only: normalize_specs checked presence/defaults/duplicates
but not present-field types, so the v2 wire codecs now
validate Option<bool> enabled/strictAutoReview, typed
string roots, sandbox-entry shape (relative legacy roots
stay decodable and fail only at core conversion, as
upstream), special-path subpath typing and duplicate
fields, approval params identity/timestamp/cwd typing,
the closed camelCase kind and network-protocol enums,
amendment shapes, externally tagged available decisions
and tagged command actions.  Wiring registry 7 points,
every registered point has a caller, plus the
permission_approval_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 15): TMPDIR=
~/workspace/.tmp-cache/ut15-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut15-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,131 ok, 0 FAIL, "all self-checks passed" (+28 over the
4,103 pre-round total: 24 depth probes + 3 count pins +
1 binary-entry gate; first run 4,114 ok / 17 FAIL as
above; runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 16 (protocol line, denominator 399
unchanged; resumed after restart drain, in-flight probes
salvaged and completed, not discarded): server-request
approval envelope wire strictness cluster after the depth
tail stayed at 0 named cases -- all ten
server_request_definitions! variants (protocol/common.rs)
with their params/response serde shapes: 0 upstream cases
transcribed (these envelope arms have none of their own
beyond the already-pinned common.rs surface), 32 checks in
codex_server_request_approval_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 32, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged file-change / command / legacy ReviewDecision
string must never read as accept/approved, a malformed
execpolicy or network-policy amendment must never widen
what runs without a prompt, a forged permissions grant,
dynamic-tool success, elicitation action, or user-input
answer must never decode, and a non-UUID legacy
conversationId (ThreadId) is not a routable approval.
Real production gaps fixed in production bodies only: the
envelope defined only five of the ten variants (file-change
/ tool-user-input / permissions / dynamic-tool / apply-patch
requests were unknown variants and their responses had no
decision validation at all), command params were Pass_object
and every other response normalized to empty specs, the
elicitation flatten missed the url and openaiForm modes and
read the form requestedSchema as an opaque Value, and
present-field typing was unchecked throughout.  Now every
variant carries its upstream shape (command/permissions
delegate to the round-15 strict v2 codecs, elicitation to
the typed MCP codecs: form requestedSchema is
McpElicitationSchema, openai/form and openaiForm keep it an
opaque Value; DynamicToolCallResult keeps exactly-one-field
with error requiring success:false; unknown fields ignored,
Option absent-or-null reads None, duplicate known fields
error).  Inherited-probe corrections to upstream semantics,
not weakened assertions: one malformed JSON literal (missing
brace, fatal at module init), conversationId conv-1 ->
UUID, DynamicToolCall namespace missing reads None
(Option<String>), and the older envelope-negative pin that
expected form requestedSchema null/{} to decode now expects
the typed-schema error.  Wiring registry 5 points, every
registered point has a caller, plus the
server_request_approval_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.

Selftest (unit-test round 16): TMPDIR=
~/workspace/.tmp-cache/ut16-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut16-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,167 ok, 0 FAIL, "all self-checks passed" (+36 over the
4,131 pre-round total: 32 depth probes + 3 count pins +
1 binary-entry gate; runs CPU/IO-starved by concurrent
tracks).  Remaining primary body occurrences 0
(unchanged).

Unit-test surface round 17 (protocol line, denominator 399
unchanged): client-request Pass_object params wire
strictness cluster after the depth tail stayed at 0 named
cases -- the eleven client_request_definitions! variants
(protocol/common.rs) whose envelope params were still
Pass_object (thread/start, thread/resume, thread/fork,
thread/turns/list, thread/items/list, plugin/list,
plugin/installed, plugin/read, plugin/install,
mcpServer/oauth/login, mcpServer/resource/read): 0
upstream cases transcribed (these envelope arms have none
of their own), 28 checks in
codex_client_request_pass_object_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 28, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged thread/start approvalPolicy (near-miss, on-failure
alias, malformed granular) or sandbox (camelCase
dangerFullAccess is the SandboxPolicy tag, not a mode)
must never decode, a resume/fork with no threadId, a
plugin/install with no pluginName, an oauth login with no
server name and a resource read with no server/uri must
never decode, and duplicate known fields must never
first-win.  First run: 4,175 ok / 24 FAIL, all in the new
surface, frozen as thread-lifecycle, list, plugin, mcp and
envelope-render clusters.  All were real production gaps
fixed in production bodies only: the envelope now delegates
all eleven variants to the strict v2 params codecs
(Pass_object removed); the thread lifecycle specs gained
present-field typing (approvalPolicy granular form,
kebab SandboxMode, reviewer alias rendering auto_review,
personality/historyMode/sessionStartSource closed enums,
scalar/config/roots typing) in the wire codecs with the
validators split into
codex_app_server_v2_strict_field_validators.ml at the
2000-line cap; dynamicTools decode through
normalize_dynamic_tool_specs (canonical/legacy, never
mixed), selectedCapabilityRoots and resume history items
(ResponseItem) are typed in the thread/turn codecs;
turns/items list params gained threadId/cursor/limit-u32/
deferOutput typing; plugin params already strict beside
the envelope are now reached on the main path; MCP oauth
login and resource read params are new strict codecs
(scopes/timeoutSecs skip-when-absent, _meta map, target
linkId required-nullable).  Wiring registry 3 points, every
registered point has a caller, plus the
client_request_pass_object_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: the envelope still
defines only the 56 client variants the common.rs surface
exercises of upstream's 200 (the rest reject as unknown
variants -- fail-closed, appserver dispatch owns the full
method table); Object_specs client variants still lack
present-field inner typing beyond presence/defaults/
duplicates.

Selftest (unit-test round 17): TMPDIR=
~/workspace/.tmp-cache/ut17-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut17-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,199 ok, 0 FAIL, "all self-checks passed" (+32 over the
4,167 pre-round total: 28 depth probes + 3 count pins +
1 binary-entry gate; first run 4,175 ok / 24 FAIL as
above; runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 18 (protocol line, denominator 399
unchanged): client-request Object_specs params wire
strictness cluster, the residual registered in round 17 --
the twenty mutating / exec / fs / environment / initialize
client_request_definitions! variants (initialize,
thread/archive, thread/goal/set|get|clear,
thread/section/move, thread/approveGuardianDeniedAction,
thread/backgroundTerminals/clean|list|terminate,
skills/extraRoots/set, marketplace/remove, fs/readFile,
fs/getMetadata, fs/watch, plugin/uninstall,
environment/add, account/sendAddCreditsNudgeEmail,
command/exec, fuzzyFileSearch/sessionUpdate): 0 upstream
cases transcribed (these envelope arms have none of their
own), 30 checks in
codex_client_request_object_specs_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 30, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged command/exec must never decode with a string or
non-string argv, a near-miss sandboxPolicy type, a
wrong-typed env value, output cap, timeout or PTY size;
fs/readFile, fs/getMetadata, fs/watch and
skills/extraRoots/set must never accept relative or
non-string AbsolutePathBuf paths; environment/add must
never decode with a wrong-typed bearer token field,
negative connect timeout or malformed skills requirement;
thread/goal/set must never accept a near-miss status or
origin; initialize must never read a string experimentalApi
as an experimental opt-in.  First run: 4,210 ok / 23 FAIL,
all in the new surface (22 probes + binary-entry gate),
frozen as command-exec, fs/roots, environment, initialize
and thread-admin/config clusters.  All were real production
gaps fixed in production bodies only: normalize_specs
checked presence/defaults/duplicates but not present-field
types, so the envelope now delegates these arms to strict
decoders (fs/readFile, skills/extraRoots/set and
plugin/uninstall reach the strict v2 codecs that already
existed beside the envelope; command_exec_params_of_json
gained argv/usize/i64/env-map/u16-size typing, with
process/spawn sharing the same field validation, and the
envelope validates sandboxPolicy through the SandboxPolicy
codec; goal origin/status and creditType are closed enums,
sectionId stays required-nullable, the guardian event stays
an opaque JsonValue as upstream).  Wiring registry 3
points, every registered point has a caller, plus the
client_request_object_specs_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: the read/list
Object_specs client arms (skills/list, hooks/list,
app/read|list|installed, thread/realtime/start|
appendSpeech, model/list, experimentalFeature/list,
remoteControl pairing/client list|revoke, config/read,
account/read), the Nullable_object account arms, the
tagged account/login/start variants and the untagged
getConversationSummary arms still lack present-field inner
typing beyond presence/defaults/duplicates; the envelope
still defines only 56 of upstream's 200 client variants
(the rest reject as unknown variants -- fail-closed).

Selftest (unit-test round 18): TMPDIR=
~/workspace/.tmp-cache/ut18-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut18-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,233 ok, 0 FAIL, "all self-checks passed" (+34 over the
4,199 pre-round total: 30 depth probes + 3 count pins +
1 binary-entry gate; first run 4,210 ok / 23 FAIL as
above; runs CPU/IO-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 19 (protocol line, denominator 399
unchanged): client-request read/list Object_specs params wire
strictness cluster, the residual registered in round 18 --
the seventeen read/list client_request_definitions! variants
(skills/list, hooks/list, app/read|list|installed,
thread/realtime/start|appendSpeech, model/list,
modelProvider/capabilities/read, experimentalFeature/list,
remoteControl/pairing/start|status, remoteControl/client/
list|revoke, collaborationMode/list, config/read,
account/read): 0 upstream cases transcribed (these envelope
arms have none of their own), 27 checks in
codex_client_request_read_list_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 27, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
skills/hooks list must never decode numeric cwds, app/read a
string appIds, app/model/feature list a negative, fractional
or overflowing u32 limit, realtime/start a near-miss
outputModality / handoff mode / version, malformed channel
prefixes, initial items or tagged transport, or a numeric
double-option prompt; remoteControl/client/list must never
decode with no environmentId against a fabricated empty id
or a near-miss order; config/read a numeric cwd and
account/read a string refreshToken must never decode.
First run: 4,242 ok / 22 FAIL, all in the new surface (20
probes + count pin + binary-entry gate), frozen as
skills/hooks, apps, realtime, model/feature, remote-control
and config clusters.  All were real production gaps fixed in
production bodies only: normalize_specs checked presence/
defaults/duplicates but not present-field types, so the
envelope now delegates these arms to strict decoders (cwds
stay Vec<PathBuf> relative-decodable, pagination limits are
u32, outputModality/version/initial-item role are snake_case
closed enums, handoff mode and client order camelCase,
initial items and transport normalize through their typed
shapes); remoteControl/client/list environmentId is
required as upstream (no serde default, only a derived
Default for internal construction), correcting the older
scope pin that constructed it from {} to the upstream
default rendering {"environmentId":""}.  The bool-only and
empty-params Object_specs arms (pairing/start, account/read,
capabilities/collaborationMode list) were already typed by
normalize_specs and are pinned as-is.  Wiring registry 3
points, every registered point has a caller, plus the
client_request_read_list_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: the Nullable_object
account arms, the tagged account/login/start variants and
the untagged getConversationSummary arms still lack
present-field inner typing beyond presence/defaults/
duplicates; the envelope still defines only 56 of
upstream's 200 client variants (the rest reject as unknown
variants -- fail-closed).

Selftest (unit-test round 19): TMPDIR=
~/workspace/.tmp-cache/protocol-ut19 dune build -j 2
--build-dir ~/workspace/.tmp-cache/protocol-ut19-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 4,264
ok, 0 FAIL, "all self-checks passed" (+31 over the 4,233
pre-round total: 27 depth probes + 3 count pins + 1
binary-entry gate; first run 4,242 ok / 22 FAIL as above;
runs CPU-starved by concurrent tracks).  Remaining primary
body occurrences 0 (unchanged).

Unit-test surface round 20 (protocol line, denominator 399
unchanged): client-request account params wire strictness
cluster, the residual registered in round 19 -- the two
Nullable_object account arms (account/rateLimits/read,
account/usage/read), the tagged account/login/start
variants and the untagged getConversationSummary arms:
0 upstream cases transcribed (these envelope arms have
none of their own), 26 checks in
codex_client_request_account_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 26, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a numeric threadId must never scope a rate-limit/usage
read to a fabricated thread, a numeric apiKey /
accessToken / chatgptAccountId / region / access-key field
must never decode as a credential, a near-miss appBrand
(Codex/chatGPT; upstream LoginAppBrand is lowercase) or
providerId (camelCase; upstream BedrockProviderId is
kebab-case) must never decode, and a numeric rolloutPath
or non-UUID conversationId must never decode as a summary
target; untagged order is pinned (string rolloutPath wins
beside a malformed conversationId, malformed rolloutPath
falls through to a valid conversationId).  First run:
4,282 ok / 12 FAIL, all in the new surface, frozen as
nullable, login, summary and make/gate clusters.  All were
real production gaps fixed in production bodies only: new
codex_app_server_account_params_codecs carries the strict
decoders (present-field typing, closed appBrand/providerId
enums, duplicate known fields error, unknown fields
ignored, Option absent-or-null reads None, bool defaults
skip when false, ThreadId UUID shape, untagged variant
order) and the envelope delegates the four arms to it
(Nullable_custom_params keeps absent-or-null params as
None); the envelope file stays under the 2000-line cap.
Wiring registry 3 points, every registered point has a
caller, plus the
client_request_account_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: the tagged Account
/ LoginAccountResponse response shapes and the server
notification Object_specs arms still lack present-field
inner typing beyond presence/defaults/duplicates; the
envelope still defines only 56 of upstream's 200 client
variants (the rest reject as unknown variants --
fail-closed).

Selftest (unit-test round 20): TMPDIR=
~/workspace/.tmp-cache/ut20-protocol dune build -j 2
--build-dir _build-ut20-protocol
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 4,294
ok, 0 FAIL, "all self-checks passed" (+30 over the 4,264
pre-round total: 26 depth probes + 3 count pins + 1
binary-entry gate; first run 4,282 ok / 12 FAIL as above;
one rerun after a runtime restart interrupted the second
run with an empty log; runs CPU-starved by concurrent
tracks).  Remaining primary body occurrences 0
(unchanged).

Unit-test surface round 21 (protocol line, denominator 399
unchanged): server-notification params wire strictness
cluster, the residual registered in round 20 -- the eight
server_notification_definitions! arms the envelope defines
(thread/status/changed, thread/goal/updated,
thread/goal/cleared, thread/settings/updated,
turn/moderationMetadata, model/safetyBuffering/updated,
thread/realtime/started,
thread/realtime/outputAudio/delta): 0 upstream cases
transcribed (these envelope arms have none of their own),
28 checks in
codex_server_notification_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 28, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a forged ThreadStatus tag or active flag, a near-miss goal
status or string i64 counter, a forged ThreadSettings
approvalPolicy (on-failure alias, numeric, malformed
granular) / sandboxPolicy tag / approvalsReviewer /
collaboration mode must never decode, a string
showBufferingUi must never read as show-the-UI, a
near-miss realtime version (V1/v4) and out-of-range audio
sampleRate/numChannels must never decode, and duplicate
known fields must never first-win.  First run: 4,306 ok /
20 FAIL, all in the new surface, frozen as status, goal,
settings, moderation/safety, realtime/audio and
make/gate clusters.  All were real production gaps fixed
in production bodies only: new
codex_app_server_notification_params_codecs carries the
strict decoders (present-field typing, closed
status/goal/reviewer/summary/personality/version enums,
ThreadSettings defaults fill, guardian_subagent alias
renders auto_review, collaboration legacy mode aliases
render default, multiAgentMode none/custom wire forms,
audio u32/u16 ranges, duplicate known fields error,
unknown fields ignored, Option absent-or-null reads
None) and the envelope delegates all eight arms to it.
Inherited-probe correction to upstream semantics, not a
weakened assertion: the older common-surface pin that
constructed ThreadSettingsUpdated from only {cwd, model}
now carries the full ThreadSettings upstream serde
requires.  Wiring registry 3 points, every registered
point has a caller, plus the
server_notification_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: the tagged Account
/ LoginAccountResponse response shapes still lack
present-field inner typing beyond presence/defaults/
duplicates; the envelope still defines only 56 of
upstream's 200 client variants and 8 server-notification
variants (the rest reject as unknown variants --
fail-closed).

Selftest (unit-test round 21): TMPDIR=
~/workspace/.tmp-cache/ut21-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut21-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then
the exe under the same TMPDIR; full protocol selfcheck:
4,326 ok, 0 FAIL, "all self-checks passed" (+32 over the
4,294 pre-round total: 28 depth probes + 3 count pins +
1 binary-entry gate; first run 4,306 ok / 20 FAIL as
above; runs CPU-starved by concurrent tracks).
Remaining primary body occurrences 0 (unchanged).

Unit-test surface round 22 (protocol line, denominator 399
unchanged): account response wire strictness cluster, the
residual registered in round 21 -- the tagged Account /
LoginAccountResponse response shapes plus the
GetAccountResponse wrapper carrying Account and
WorkspaceRouting: 0 upstream cases transcribed (these
response arms have none of their own), 28 checks in
codex_account_response_wire_strict_unit_depth_probes.ml
(lion four-way: pure semantics 28, mock IO 0, blocked 0 in
this surface, implementation detail 0).  Fail-open probes:
a numeric email / workspaceName / planType must never
decode as an identified workspace account, an unrecognized
planType string folds to unknown via serde(other) and never
keeps the forged spelling (auth-side hc/education aliases
do not apply), a numeric loginId / authUrl / verificationUrl
/ userCode must never decode as a login flow, a string
requiresOpenaiAuth or numeric userId must never decode, a
near-miss accountRoutingOverride (noConstraint/no_constraint/
US/us-cr) must never decode, and duplicate known fields must
never first-win.  First run: 4,340 ok / 18 FAIL, all in the
new surface, frozen as account, login-response, get-account/
routing and envelope/gate clusters.  All were real
production gaps fixed in production bodies only: new
codex_app_server_account_response_codecs carries the strict
decoders (present-field typing, PlanType lowercase spellings
reused from Codex_auth_account_plan_types with the
serde(other) fold, bedrock managed-credentials bool default,
routing override closed enum, duplicate known fields error,
unknown fields ignored, Option absent-or-null reads None)
and the envelope delegates account/login/get-account to it;
make_client_response now validates the LoginAccount /
GetAccount responses instead of dropping every
non-ThreadStart response to an empty object.  Wiring
registry 4 points, every registered point has a caller, plus
the account_response_wire_strict_depth_gate sub-path
re-exported from the binary protocol entry.  ococ overlap
registered only; nothing reused.  Remaining: depth tail 0
named cases, plus the 1 macOS-blocked case from round 2
awaiting a native host; no denominator change, no
cross-track sum.  Registered residual: make_client_response
still drops other defined variants' responses to an empty
object (only ThreadStart / LoginAccount / GetAccount carry
typed response shapes); the envelope still defines only 56
of upstream's 200 client variants and 8 server-notification
variants (the rest reject as unknown variants --
fail-closed).

Selftest (unit-test round 22): TMPDIR=
~/workspace/.tmp-cache/ut22-protocol dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut22-protocol-build
./occx/lib/protocol/codex_protocol_selfcheck.exe, then the
exe under the same TMPDIR; full protocol selfcheck: 4,358
ok, 0 FAIL, "all self-checks passed" (+32 over the 4,326
pre-round total: 28 depth probes + 3 count pins + 1
binary-entry gate; first run 4,340 ok / 18 FAIL as above;
runs CPU-starved by concurrent tracks).  Remaining primary
body occurrences 0 (unchanged).
