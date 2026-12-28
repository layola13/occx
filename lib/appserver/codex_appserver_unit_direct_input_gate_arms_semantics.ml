(* Unit-test transcription round 13 (appserver line):
   direct-input gate wiring across every production arm,
   semantic 1:1 from upstream app-server/src/
   request_processors/thread_input.rs
   (can_accept_direct_input / ensure_direct_input_allowed),
   thread_processor.rs (thread_revert_response,
   thread_compact_start_inner, thread_shell_command_inner,
   thread_approve_guardian_denied_action_inner),
   turn_processor.rs (turn_start_inner,
   thread_guardian_review, thread_prepare_approved_plan,
   thread_settings_update_inner, turn_settings_update,
   thread_inject_items_response_inner, turn_steer_inner,
   prepare_realtime_conversation_thread behind realtime
   start/appendAudio/appendText/appendSpeech/stop,
   review_start), thread_goal_processor.rs
   (state_db_for_materialized_thread: GoalAccess::Mutate
   gates goal set/clear, Read leaves goal get ungated),
   thread_queue_processor.rs (add/update/start gate,
   list/delete/reorder ungated, unloaded spawned
   sub-agent wording) and mcp_processor.rs
   (call_mcp_server_tool gates after load, before the
   server lookup).

   Lion four-class: pure semantic = gate predicate (round 7
   module), gated/ungated arm tables and verbatim wording
   below; mock IO = direct processor dispatch probes in
   codex_selftest.ml (v2/v3 thread-spawn sub-agent rejects
   on every gated arm with no mutation landing, v1
   sub-agent and ungated arms pass, guard order pins);
   blocked = live execution behind a passing gate (core
   compaction/revert/settings/goal/queue/realtime/guardian
   machinery, MCP tool execution) and the 14 native census
   arms (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail = the
   account-marketplace env supply of the blocked predicate
   (thread_direct_input_blocked) standing in for
   load_thread + configured_snapshot, and queue unloaded
   detection via the store loaded flag standing in for
   thread_manager membership.
   ococ overlap: none (no app-server direct-input surface);
   registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/thread_input.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server/src/request_processors/thread_goal_processor.rs", 0);
    ("app-server/src/request_processors/thread_queue_processor.rs", 0);
    ("app-server/src/request_processors/mcp_processor.rs", 0);
  ]

let invalid_request_error_code = -32600

let direct_input_error =
  "direct app-server input is not allowed for multi-agent v2 \
   sub-agents"

let unloaded_subagent_error =
  "direct app-server input is not allowed for unloaded spawned \
   sub-agents"

(* Every wire whose upstream arm runs
   ensure_direct_input_allowed after the thread load (queue
   arms after require_thread: ephemeral/archived first).
   Arms wired before this round: turn/start, turn/steer,
   review/start, thread/inject_items, thread/shellCommand,
   thread/approveGuardianDeniedAction. *)
let gated_arms =
  [
    "turn/start";
    "turn/steer";
    "review/start";
    "thread/inject_items";
    "thread/shellCommand";
    "thread/approveGuardianDeniedAction";
    "thread/compact/start";
    "thread/revert";
    "thread/settings/update";
    "turn/settings/update";
    "thread/goal/set";
    "thread/goal/clear";
    "thread/queue/add";
    "thread/queue/update";
    "thread/queue/start";
    "mcpServer/tool/call";
    "thread/guardianReview";
    "thread/prepareApprovedPlan";
    "thread/realtime/start";
    "thread/realtime/appendAudio";
    "thread/realtime/appendText";
    "thread/realtime/appendSpeech";
    "thread/realtime/stop";
  ]

(* Adjacent arms upstream deliberately leaves ungated:
   goal get is GoalAccess::Read, queue list/delete/reorder
   never call the queue gate, environment attach and the
   background-terminal arms submit without it.  Gating
   these would over-block. *)
let ungated_arms =
  [
    "thread/goal/get";
    "thread/queue/list";
    "thread/queue/delete";
    "thread/queue/reorder";
    "thread/environment/attach";
    "thread/backgroundTerminals/list";
    "thread/backgroundTerminals/clean";
    "thread/backgroundTerminals/terminate";
    "thread/name/set";
    "thread/realtime/listVoices";
  ]

(* thread_queue_processor.rs ensure_direct_input_allowed:
   a loaded thread gates on the v2-runtime predicate; an
   unloaded thread-spawn sub-agent rejects with the
   unloaded wording regardless of multi-agent version
   (the version lives in rollout history the queue arm
   does not read). *)
let queue_gate_error ~loaded ~subagent_thread_spawn
    ~multi_agent_version =
  if loaded then
    if
      Codex_appserver_unit_turn_input_value_semantics
      .direct_input_blocked ~subagent_thread_spawn
        ~multi_agent_version
    then Some direct_input_error
    else None
  else if subagent_thread_spawn then Some unloaded_subagent_error
  else None
