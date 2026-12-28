(* Differential scan registry: thread-history builder + state
   runtime workers (T2 protocol; registration only, not-run).
   Earlier registries total 252 surfaces; this module adds
   39 entries mirrored in COVERAGE.md. Standing entry:
   filename-norm scan, semantic class names only. Reuse entry/
   verdict shapes from Codex_differential_scan_registry and the
   combined registry from Codex_scan_registry_policy_records;
   no ocaml_opencode_lib dependency. *)
module Scan_registry = Codex_differential_scan_registry
module Scan_policy_records = Codex_scan_registry_policy_records
open Scan_registry
let e name upstream occx method_ delta notes : scan_entry =
  { se_name = name; se_upstream = upstream; se_occx_module = occx;
    se_method = method_; se_version_delta = delta; se_notes = notes }
let scan_registry_thread_workers : scan_entry list =
  [ e "filename-norm standing scan" "occx/lib/protocol/*.ml filenames"
      "Codex_scan_registry_thread_workers" Golden_files "none known" "drive: list protocol filenames; expect zero serial/index/round/part/tail/longtail/deep/misc/extra names";
    e "build turns from rollout items" "app-server-protocol/src/protocol/thread_history.rs build_turns_from_rollout_items"
      "Codex_thread_history_builder" Golden_files "uuid injected" "drive: legacy+explicit turns, compaction-only, rollback; expect Turn list ids/status/items";
    e "builder snapshots positions" "thread_history.rs active_turn_*/turn_snapshot"
      "Codex_thread_history_builder" State_compare "none known" "drive: open/finished/empty builder; expect metadata/id/position/start index";
    e "change set accumulator" "thread_history.rs ThreadHistoryChangeAccumulator"
      "Codex_thread_history_builder" State_compare "none known" "drive: repeat item/turn changes + rollback removal; expect first order, latest snapshot, drops";
    e "collect changes item times" "thread_history.rs collect_changes"
      "Codex_thread_history_builder" State_compare "none known" "drive: canonical lifecycle then legacy times; expect published started/completed ms";
    e "user message turn routing" "thread_history.rs handle_user_message/build_user_inputs"
      "Codex_thread_history_builder" Golden_files "none known" "drive: implicit/explicit/compaction turns, image+audio order complete/incomplete; expect content order";
    e "agent message moderation id" "thread_history.rs handle_agent_message"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: empty, moderation item_id, phase/citation; expect id choice and payload";
    e "reasoning append merging" "thread_history.rs handle_agent_reasoning{,_raw_content}"
      "Codex_thread_history_builder" State_compare "none known" "drive: summary/raw appends after reasoning vs other item; expect merged or new item";
    e "materialized lifecycle gating" "thread_history.rs handle_materialized_item_lifecycle"
      "Codex_thread_history_builder" Golden_files "none known" "drive: plan empty, image_view environment, skipped kinds; expect upsert set";
    e "legacy item times idless" "thread_history.rs record_item_times/has_idless_legacy_copy"
      "Codex_thread_history_builder" State_compare "none known" "drive: synthetic-id kinds vs canonical; expect times recorded or ignored";
    e "web search begin end" "thread_history.rs handle_web_search_{begin,end}"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: begin placeholder then end query/action/results; expect single upserted item";
    e "exec command turn routing" "thread_history.rs handle_exec_command_{begin,end}"
      "Codex_thread_history_builder" State_compare "none known" "drive: late end after newer turn, zero times; expect original-turn item, untimed legacy";
    e "guardian assessment status" "thread_history.rs handle_guardian_assessment"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: in-progress/denied/aborted/timed-out/approved; expect status or drop";
    e "patch and approval routing" "thread_history.rs patch/apply-patch handlers"
      "Codex_thread_history_builder" State_compare "none known" "drive: empty vs named turn_id; expect current vs named turn placement";
    e "dynamic tool call lifecycle" "thread_history.rs dynamic tool handlers"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: request, success/failure response, content conversion; expect status/duration";
    e "mcp tool call lifecycle" "thread_history.rs mcp tool handlers"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: begin/end Ok/Err, app context; expect result/error arms";
    e "image generation lifecycle" "thread_history.rs image generation handlers"
      "Codex_thread_history_builder" Golden_files "none known" "drive: begin placeholder, end saved path/metadata; expect item fields";
    e "collab spawn interaction" "thread_history.rs collab spawn/interaction"
      "Codex_thread_history_builder" State_compare "none known" "drive: receiver present/absent, errored status; expect status/receivers/states";
    e "collab wait terminal guard" "thread_history.rs handle_collab_waiting_end"
      "Codex_thread_history_builder" State_compare "none known" "drive: already terminal wait, rejected targets, sorted receivers; expect guard/status";
    e "collab close resume activity" "thread_history.rs close/resume/sub-agent"
      "Codex_thread_history_builder" Oracle_bytes "none known" "drive: begin/end statuses, occurred time; expect items and legacy completion";
    e "review mode upsert" "thread_history.rs entered/exited review mode"
      "Codex_thread_history_builder" Golden_files "none known" "drive: unknown turn creation, fallback review text; expect turn+item";
    e "error turn status gate" "thread_history.rs handle_error"
      "Codex_thread_history_builder" State_compare "none known" "drive: affects vs non-affects error info, no current turn; expect failed or unchanged";
    e "turn aborted complete matching" "thread_history.rs handle_turn_{aborted,complete}"
      "Codex_thread_history_builder" State_compare "none known" "drive: exact id, finished turn, generated-id fallback, terminal error; expect status/error/times";
    e "thread rollback renumber" "thread_history.rs handle_thread_rollback"
      "Codex_thread_history_builder" State_compare "none known" "drive: n zero/partial/all/negative; expect removed ids and next item index";
    e "hook prompt response item" "protocol/src/items.rs parse_hook_prompt_message"
      "Codex_thread_history_builder" Golden_files "new id injected" "drive: multi-fragment, legacy single, blank hook_run_id, non-text; expect item or drop";
    e "turn item index threshold" "thread_history.rs TurnItemIndex"
      "Codex_thread_history_builder" State_compare "none known" "drive: 31/32 items, duplicate ids, remove rebuild; expect first-occurrence positions";
    e "goal replace insert budget" "state/src/runtime/goals.rs replace/insert_thread_goal"
      "Codex_state_runtime_workers" State_compare "uuid/clock injected" "drive: active over budget, insert over complete vs active; expect status/returning row";
    e "goal update arms" "state/src/runtime/goals.rs update_thread_goal"
      "Codex_state_runtime_workers" State_compare "clock injected" "drive: four status/budget arms, expected id mismatch; expect CASE status or none";
    e "goal accounting modes" "state/src/runtime/goals.rs account_thread_goal_usage"
      "Codex_state_runtime_workers" State_compare "clock injected" "drive: four modes, zero/clamped deltas, budget crossing; expect unchanged/updated";
    e "goal deferral snapshot" "state/src/runtime/goals.rs snapshot/deferral"
      "Codex_state_runtime_workers" State_compare "none known" "drive: snapshot replace, deferral has/clear; expect rows";
    e "log insert prune partitions" "state/src/runtime/logs.rs insert_logs/prune_logs_after_insert"
      "Codex_state_runtime_workers" State_compare "none known" "drive: thread/threadless/null-process over byte+row caps; expect retained newest rows";
    e "log query filters" "state/src/runtime/logs.rs query_logs/max_log_id"
      "Codex_state_runtime_workers" Oracle_bytes "none known" "drive: levels/time/like/thread/search/after-id; expect SQL binds and order";
    e "feedback logs assembly" "state/src/runtime/logs.rs query_feedback_logs"
      "Codex_state_runtime_workers" Golden_files "timestamp injected" "drive: hook timing reported thread, byte cap whole lines; expect chronological bytes";
    e "thread paginated promotion" "state/src/runtime/threads.rs mark_thread_paginated"
      "Codex_state_runtime_workers" State_compare "none known" "drive: blank name, guardian legacy name, existing name; expect preserved name";
    e "spawn edge graph queries" "state/src/runtime/threads.rs spawn edges"
      "Codex_state_runtime_workers" State_compare "none known" "drive: children/descendants status filter, insert-if-absent; expect BFS order";
    e "thread upsert conflict arms" "state/src/runtime/threads.rs upsert_thread_metadata"
      "Codex_state_runtime_workers" State_compare "timestamps injected" "drive: paginated downgrade, git/preview preservation, recency case; expect row";
    e "thread timestamp allocation" "state/src/runtime/threads.rs allocate_thread_timestamp"
      "Codex_state_runtime_workers" State_compare "none known" "drive: new/old/hot-bucket candidates; expect allocated millis and mark";
    e "thread delete strict order" "state/src/runtime/threads.rs delete_threads_strict"
      "Codex_state_runtime_workers" State_compare "none known" "drive: empty set, failure retry state; expect step order and rows affected";
    e "memory startup claim scan" "state/src/runtime/memories.rs claim_stage1_jobs_for_startup"
      "Codex_state_runtime_workers" State_compare "clock injected" "drive: age/idle windows, scan/max bounds, stale probes; expect claimed set";
  ]
let scan_registry_thread_workers_count =
  List.length scan_registry_thread_workers
let scan_registry_all =
  Scan_policy_records.scan_registry_all @ scan_registry_thread_workers
let scan_registry_all_count = List.length scan_registry_all
