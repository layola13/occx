(* Differential-loop scan registry expansion: state sqlite/
   telemetry, permissions protected targets, prompts model
   messages, executed-tool-call metadata (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   NO comparison execution, registration only).

   Earlier registries total 159 surfaces. This module
   registers the surfaces made auditable by the semantic-
   rename + long-tail transcription round: 29 new entries,
   mirrored in COVERAGE.md; keep the two in sync. Every
   verdict not-run. Notes name the concrete drive input and
   the expected surface to diff.

   Standing entry (user rule, every round): filename-norm
   scan -- no serial/index/round-numbered or non-semantic
   filenames (roundNN, _rNN, partN, _N, vN suffixes, tail/
   longtail/deep/misc/extra style suffixes) may remain in
   occx/lib/protocol; filenames must be true semantic class/
   module names. Re-check each round before reporting.

   Reuse: entry/verdict shapes from
   Codex_differential_scan_registry, combined registry from
   Codex_scan_registry_item_projection; ococ has no codex
   differential registry; no dune dependency on the ococ
   library. Paths/names verbatim (copy-first). *)

module Scan_registry = Codex_differential_scan_registry
module Scan_item_projection = Codex_scan_registry_item_projection

open Scan_registry

let e name upstream occx method_ delta notes : scan_entry =
  { se_name = name; se_upstream = upstream; se_occx_module = occx;
    se_method = method_; se_version_delta = delta; se_notes = notes }

let scan_registry_prompts_state : scan_entry list =
  [ e "filename-norm standing scan"
      "occx/lib/protocol/*.ml filenames"
      "Codex_scan_registry_prompts_state" Golden_files "none known"
      "drive: list protocol filenames each round; expect zero serial/index/round/part/tail/longtail/deep/misc/extra names, semantic class names only";
    e "sqlite config constructors + runtime db paths"
      "state/src/sqlite.rs SqliteConfig/RuntimeDbSpec"
      "Codex_state_sqlite_telemetry" Oracle_bytes "none known"
      "drive: from_sqlite_home/testing/testing_on_nfs, local logs home; expect 7 runtime paths, legacy logs path, reclamation filter";
    e "sqlite validate_log_dir conflicts"
      "state/src/sqlite.rs validate_log_dir"
      "Codex_state_sqlite_telemetry" Oracle_bytes "none known"
      "drive: log_dir equal/ancestor of db and -wal/-shm/-journal sidecars; expect InvalidInput wording";
    e "sqlite pool open plans"
      "state/src/sqlite.rs open_in_memory/read_only/legacy_logs pools"
      "Codex_state_sqlite_telemetry" State_compare "none known"
      "drive: in-memory, read-only busy timeout, legacy cleanup absent/enforced-NFS; expect plan fields";
    e "db telemetry record bodies"
      "state/src/telemetry.rs record_*"
      "Codex_state_sqlite_telemetry" Oracle_bytes "none known"
      "drive: corruption/init/backfill/fallback/log-write/queue-drop/reclamation; expect metric names, tags, saturating bytes";
    e "db telemetry error classification"
      "state/src/telemetry.rs classify_error/classify_sqlite_code"
      "Codex_state_sqlite_telemetry" Oracle_bytes "none known"
      "drive: extended codes 5/6/2067, pool timeout, migrate/serde/io chain order; expect class strings";
    e "process db telemetry install-once"
      "state/src/telemetry.rs install_process_db_telemetry"
      "Codex_state_sqlite_telemetry" State_compare "none known"
      "drive: install twice; expect first wins, second false";
    e "rollout images standalone entry plans"
      "state/src/sqlite/rollout_images.rs"
      "Codex_state_sqlite_telemetry" State_compare "none known"
      "drive: standalone config, read-only, deletion, write staging, delete_thread_images; expect plans/owner filtering";
    e "protected link paths symlink chains"
      "protocol/src/permissions/protected_targets.rs protected_link_paths"
      "Codex_permissions_protected_targets" State_compare
      "fs probes injected"
      "drive: metadata link, literal denial missing suffix, cycle, 40-link cap, .. traversal; expect Entry/Subtree sets + wording";
    e "metadata link paths + resolve denied path"
      "protocol/src/permissions/protected_targets.rs"
      "Codex_permissions_protected_targets" Oracle_bytes
      "fs probes injected"
      "drive: relative .. target, dangling link, cyclic denial; expect subtree destination or cyclic error";
    e "seatbelt allows_grant + denial spellings"
      "protocol/src/permissions/protected_targets.rs SeatbeltEntries"
      "Codex_permissions_protected_targets" Oracle_bytes
      "macOS-only upstream, modelled"
      "drive: strict-descendant name+target, spelling hits; expect grant verdicts";
    e "ambient metadata protection fallback"
      "protocol/src/permissions/protected_targets.rs protect_ambient_metadata"
      "Codex_permissions_protected_targets" State_compare
      "fs probes injected"
      "drive: resolution error, LinuxMounts symlink ancestor; expect read-only root fallback";
    e "executor context path validation"
      "protocol/src/permissions/target.rs validate_context_paths"
      "Codex_permissions_protected_targets" Oracle_bytes "none known"
      "drive: convention mismatch, tmpdir denial w/o metadata, home glob w/o home; expect exact error strings";
    e "unreadable roots with context"
      "protocol/src/permissions/target.rs get_unreadable_roots_with_context"
      "Codex_permissions_protected_targets" Oracle_bytes "none known"
      "drive: filesystem-root denial omitted, tmpdir metadata missing; expect deduped roots or error";
    e "approved command entries"
      "protocol/src/permissions/target.rs for_approved_command"
      "Codex_permissions_protected_targets" Oracle_bytes "none known"
      "drive: protected metadata denied vs allowed; expect root+metadata write entries";
    e "path access matcher precedence"
      "protocol/src/permissions/path_access.rs PathAccessMatcher"
      "Codex_permissions_protected_targets" Oracle_bytes "none known"
      "drive: deepest root wins, deny/read/write tie-break, ambiguous root, convention mismatch; expect access modes";
    e "metadata write denial + allows reopening"
      "protocol/src/permissions/path_access.rs"
      "Codex_permissions_protected_targets" Oracle_bytes "none known"
      "drive: .git under writable root, reopening root, alias-only grant; expect denial/reopen verdicts";
    e "prompts templates verbatim"
      "prompts/templates/**"
      "Codex_prompts_model_messages" Golden_files "none known"
      "drive: diff embedded template constants against upstream files byte-exact";
    e "resolved model messages accessors"
      "prompts/src/model_messages.rs ResolvedModelMessages"
      "Codex_prompts_model_messages" Oracle_bytes "none known"
      "drive: catalog vs bundled, empty-string overrides, bounded guidance fallbacks; expect resolved text/source";
    e "description prefix budget validation"
      "prompts/src/model_messages.rs validate_description_prefix_budget"
      "Codex_prompts_model_messages" Oracle_bytes "none known"
      "drive: trimmed prefix totals over/under 512 and custom limit; expect exact error wording";
    e "guardian policy/classifier composition"
      "prompts/src/guardian_instructions.rs"
      "Codex_prompts_model_messages" Golden_files "none known"
      "drive: placeholder-like policy text stays literal, output contract dedupe, token cap; expect composed bodies";
    e "guardian rejection rendering"
      "prompts/src/guardian_instructions.rs render_guardian_rejection"
      "Codex_prompts_model_messages" Oracle_bytes "none known"
      "drive: empty vs present rationale; expect exact feedback text";
    e "realtime backend prompt preparation"
      "prompts/src/realtime.rs prepare_realtime_backend_prompt"
      "Codex_prompts_model_messages" Oracle_bytes "none known"
      "drive: config override, explicit null, omitted with name substitution; expect prompt text";
    e "review request resolution"
      "prompts/src/review_request.rs"
      "Codex_prompts_model_messages" Oracle_bytes "none known"
      "drive: uncommitted/base-branch merge-base/backup/commit/custom empty; expect prompts + hints";
    e "without update-plan instructions"
      "prompts/src/update_plan_instructions.rs"
      "Codex_prompts_model_messages" Golden_files "none known"
      "drive: planning sections, progress visibility, checklist bullets with continuations; expect stripped text";
    e "executed tool call metadata bytes"
      "protocol/src/models/executed_tool_calls.rs executed_tool_call_metadata_bytes"
      "Codex_executed_tool_calls_metadata" Oracle_bytes "none known"
      "drive: cell/complete/calls field combinations; expect exact serialized byte counts";
    e "bound executed tool calls shedding"
      "protocol/src/models/executed_tool_calls.rs bound_executed_tool_calls_for_message"
      "Codex_executed_tool_calls_metadata" State_compare "none known"
      "drive: over-budget sources/metadata/arguments; expect shedding order, inventory preserved";
    e "tool result sources/body bounds"
      "protocol/src/models/executed_tool_calls.rs ToolResultSources/Body"
      "Codex_executed_tool_calls_metadata" Oracle_bytes "none known"
      "drive: 32-source/128-byte limits, encrypted blocks, depth 64, 1MiB; expect keep/discard verdicts";
    e "mcp content block projection"
      "protocol/src/models/mcp_content.rs"
      "Codex_executed_tool_calls_metadata" Oracle_bytes "none known"
      "drive: text/encrypted/image detail/audio/resource blocks, json fallback; expect projected items";
  ]

let scan_registry_prompts_state_count =
  List.length scan_registry_prompts_state

let scan_registry_all =
  Scan_item_projection.scan_registry_all @ scan_registry_prompts_state

let scan_registry_all_count = List.length scan_registry_all
