(* Completeness deepening round 48 (appserver line, dispatch
   round 47): executable decision core for the thread lifecycle
   census entries: thread_unsubscribe.rs (idle-unload delay
   resolution, unsubscribe status sequence, turn-running and
   cached-status preservation, v2 child idle eviction),
   thread_revert.rs (ephemeral/missing-turn rejection, paginated
   history replacement, fork cutoff and multi-agent version
   preservation, active-turn interrupt), thread_read.rs
   (file-id/root-turn preservation, provider-error preservation),
   thread_inject_items.rs (retention mapping, ordering, wake,
   configuration_update forgery rejection, delegation sender
   metadata), thread_read_state.rs (experimental gate, broadcast
   audience, terminal-activity receipts, revision conflicts,
   revert retirement) and remote_thread_store.rs (non-local store
   gates, repeated cursor, ephemeral read skip, delete without
   local persistence, cold-resume recheck)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live listener timers, core
   history truncation/injection, sqlite/rollout persistence,
   model turns and the remote store stay behind these
   decisions.  Overlap registered only: ococ has thread/session
   handling but no app-server thread/unsubscribe, thread/revert,
   thread/readState or thread/injectItems dispatch; no ococ code
   linked.  Production deviation fixed this round:
   thread/readState/update ignored [expectedRevision], so a stale
   writer silently overwrote the receipt; it now reports the
   upstream -32600 "read state changed" conflict carrying
   {reason: readStateConflict, readState: current} and changes
   nothing. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/thread_unsubscribe.rs", 861);
    ("app-server/tests/suite/v2/thread_revert.rs", 798);
    ("app-server/tests/suite/v2/thread_read.rs", 3620);
    ("app-server/tests/suite/v2/thread_inject_items.rs", 858);
    ("app-server/tests/suite/v2/thread_read_state.rs", 321);
    ("app-server/tests/suite/v2/remote_thread_store.rs", 893);
  ]

(* ---------- thread/unsubscribe: delay and status ---------- *)

(* thread_unload_delay_secs: a per-thread start override beats
   the root config in both directions (1 over 0, 0 over 1800);
   without an override the root value stands. *)
let effective_unload_delay ~root ~per_thread =
  match per_thread with Some delay -> delay | None -> root

let unsubscribe_delay_cases =
  [
    (* label, root, per-thread, expected *)
    ("zero_delay", 0, None, 0);
    ("one_second_delay", 1, None, 1);
    ("per_thread_one_second_delay", 0, Some 1, 1);
    ("immediate_ephemeral", 1800, Some 0, 0);
    ("immediate_persistent", 1800, Some 0, 0);
  ]

(* First unsubscribe of a subscribed loaded thread reports
   unsubscribed; a second one before idle unload reports
   notSubscribed (ephemeral, persistent and composer-prediction
   threads alike) and still emits no thread/closed. *)
let unsubscribe_status ~loaded ~was_subscribed =
  if not loaded then "notLoaded"
  else if was_subscribed then "unsubscribed"
  else "notSubscribed"

(* Idle unload fires only with no subscribers, no active turn
   and the delay elapsed since the thread last went idle; a
   subscribed idle thread stays loaded even at delay 0, and an
   active turn keeps running past unsubscribe (the countdown
   restarts fresh when the turn finishes). *)
let idle_unload_due ~subscribers ~turn_active ~idle_secs ~delay_secs =
  subscribers = 0 && (not turn_active) && idle_secs >= delay_secs

let resubscribe_cancels_pending_unload = true
let loaded_list_before_unload = [ "thread" ]
let closed_notification_thread_id = "thread"
let status_after_unload = "notLoaded"
let resume_after_unload_status = "idle"

(* Immediate unloading preserves durable history: cold resume
   returns the same thread with its one turn, and the resumed
   runtime uses the server default delay, not the old per-thread
   override (a fresh unsubscribe emits no immediate close). *)
let cold_resume_turn_count = 1
let cold_resume_uses_server_default_delay = true

(* Unsubscribing preserves the cached status before idle unload:
   a systemError thread resumes as systemError, not idle. *)
let cached_status_preserved ~cached = cached
let cached_status_case = "systemError"

(* ---------- v2 child idle eviction ---------- *)

(* Queue-only mail to an evicted v2 child starts no turn (the
   child request count stays 2); a direct resume of the unloaded
   sub-agent is rejected, the loaded list keeps only the parent,
   and the follow-up reloads the child with mail and context
   intact (4 child requests total, initial child result and both
   queued messages in the reloaded request, inference traced
   across eviction in 2 runtime cells / 1 bundle). *)
let child_direct_resume_error_contains =
  "cannot resume an unloaded multi-agent v2 sub-agent"

let child_loaded_list_after_eviction = [ "parent" ]
let child_requests_after_queue_only_mail = 2
let child_requests_total = 4
let child_reloaded_messages =
  [ "Remember the initial child result"; "Unread note for later";
    "Continue the child task" ]

let child_trace_bundles = 1
let child_trace_runtime_cells = 2

(* ---------- thread/revert ---------- *)

(* Ephemeral threads reject revert in both history modes with
   -32600 and lose no context: the follow-up request still
   carries the prior user and assistant messages. *)
let revert_ephemeral_error = (-32600, "ephemeral threads do not support thread/revert")
let revert_ephemeral_context_kept =
  [ ("user", "Remember this task"); ("assistant", "Remembered answer") ]

let revert_missing_turn_error before_turn_id =
  "turn not found: " ^ before_turn_id

(* Reverting before turn N keeps the strict prefix: the response
   thread carries no turns, itemsBackwardsCursor is present, the
   turns page is the kept prefix and every paged item belongs to
   a kept turn; the next turn's model input contains the kept
   and new texts, never the reverted one. *)
let revert_kept_turns turns before_turn_id =
  let rec take acc = function
    | [] -> None
    | turn :: _ when turn = before_turn_id -> Some (List.rev acc)
    | turn :: rest -> take (turn :: acc) rest
  in
  take [] turns

let revert_response_turns_empty = true
let revert_items_cursor_present = true
let revert_notification = "thread/reverted"
let revert_next_turn_service_tier = "priority"
let revert_next_turn_has_personality = false

(* Resuming by the pre-revert rollout path is stale; resume by
   thread id instead. *)
let revert_stale_path_error_contains =
  [ "stale path"; "omit path and resume by thread id" ]

(* Revert preserves the fork cutoff (forked_from_ordinal_exclusive)
   across cold resume, and the model-selected multi-agent version
   across both live reload and cold resume. *)
let revert_preserves_fork_cutoff = true
let revert_preserves_multi_agent_version restart =
  ignore restart;
  true

(* Reverting the active turn interrupts it, keeps the thread
   loaded, restores the pre-turn settings (approval policy,
   effort, collaboration mode) and emits thread/settings/updated
   before turn/completed with status interrupted. *)
let revert_active_turn_status = "interrupted"
let revert_keeps_thread_loaded = true
let revert_restored_approval_policy = "never"
let revert_notification_order =
  [ "thread/settings/updated"; "turn/completed" ]

(* ---------- thread/read: file/root and provider error ---------- *)

(* A completed turn's image file id and causal root turn id
   survive thread/read in legacy and paginated modes, a restart,
   and thread/turns/list. *)
let read_preserved_file_id = "file_123"
let read_preserved_root_turn_id = "causal-root"
let read_preserves_across_restart = true
let read_turns_list_root_preserved = true

type provider_error_case = {
  wire_code : string;
  error_info : string;
  provider_message : string;
  expected_message : string;
}

(* Provider failures are preserved verbatim in kind: spend-limit
   codes map to their canonical message, gateway/model/hook
   messages pass through; the live error is not retried, the
   completed turn carries the same error, the thread reads back
   systemError, and the next turn completes under a new id after
   exactly one provider request. *)
let provider_error_cases =
  [
    { wire_code = "spend_limit_reached";
      error_info = "gatewaySpendLimitExceeded";
      provider_message = "Ask in #ai-access.";
      expected_message = "Ask in #ai-access." };
    { wire_code = "api_key_spend_limit_exceeded";
      error_info = "apiKeySpendLimitExceeded";
      provider_message = "Request denied";
      expected_message = "Your API key has reached its spend limit." };
    { wire_code = "project_spend_limit_exceeded";
      error_info = "projectSpendLimitExceeded";
      provider_message = "Request denied";
      expected_message = "Your API project has reached its spend limit." };
    { wire_code = "organization_spend_limit_exceeded";
      error_info = "organizationSpendLimitExceeded";
      provider_message = "Request denied";
      expected_message =
        "Your API organization has reached its spend limit." };
    { wire_code = "model_not_found";
      error_info = "modelNotFound";
      provider_message = "Access to this deployment ended.";
      expected_message = "Access to this deployment ended." };
    { wire_code = "inference_hook_denied";
      error_info = "inferenceHookDenied";
      provider_message = "Blocked by the workspace hook.";
      expected_message = "Blocked by the workspace hook." };
  ]

let provider_error_will_retry = false
let provider_error_turn_status = "failed"
let provider_error_thread_status = "systemError"
let provider_error_request_count = 1
let provider_error_next_turn_completes = true

(* ---------- thread/injectItems ---------- *)

type injection_retention =
  | Bare_item
  | Retention_default
  | Always_in_thread
  | Always_in_children

(* Persisted envelope: client_authored is false for every
   injected item; retain_across_windows is absent for a bare
   item, false for default and alwaysInChildren, true only for
   alwaysInThread. *)
let injected_client_authored = false

let retain_across_windows = function
  | Bare_item -> None
  | Retention_default -> Some false
  | Always_in_thread -> Some true
  | Always_in_children -> Some false

(* Injection alone starts no model request and pollutes the
   thread memory mode; agent mail wakes a turn only with the
   wake feature on (legacy/paginated without it stay silent). *)
let inject_starts_request = false
let inject_memory_mode = "polluted"

let agent_mail_wakes ~wake_feature = wake_feature
let inject_expected_requests ~wake_feature = if wake_feature then 2 else 1

(* Model-input ordering: standard initial (environment) context,
   then injected items, then the user prompt; private harness
   metadata never enters the provider request, and the named
   unpaired tool output is sent. *)
let inject_input_order =
  [ "environment_context"; "injected"; "user_prompt" ]

let inject_metadata_in_provider_request = false
let inject_named_tool_output_sent = true
let inject_additional_context_persisted =
  [ ("developer", Some true); ("function_call_output", None) ]

(* A forged configuration_update is rejected via injectItems and
   via turn/start input, before and after resume; only the
   legitimate injected item reaches the model. *)
let forged_configuration_update_error_contains = "configuration_update"
let forged_item_reaches_model = false

(* Injecting after a turn persists sequence metadata and the
   item is absent from the earlier request, present in the
   next. *)
let inject_after_turn_metadata = (5, 3)
let inject_after_turn_request_count = 2

(* Delegation tool output with retain=true is always retained
   and keeps sender metadata whose receiver_message_id is the
   output item id; the model sees name/namespace/output only. *)
let delegation_always_retained = true
let delegation_model_output =
  ("function_call_output", "send_message_to_thread", "codex_app")

(* ---------- thread/readState ---------- *)

(* readState methods require the experimental capability; the
   changed notification reaches experimental clients that did
   not opt out, subscribed or not, and never stable or
   opted-out clients. *)
let read_state_requires_experimental = true

let read_state_broadcast_recipient ~experimental ~opted_out =
  experimental && not opted_out

type first_unread = Read | Thread_start | Turn of string

(* Terminal activity marks first_unread at the completed turn;
   loading a snapshot never acknowledges it; thread/list carries
   the same receipt; explicit unread moves it to threadStart,
   explicit read clears it.  Ordinary and agent-created threads
   behave alike. *)
let read_state_after_terminal turn_id = Turn turn_id
let read_state_snapshot_acknowledges = false
let read_state_unread_operation = Thread_start
let read_state_read_operation = Read
let read_state_agent_created_same = true

(* A stale expectedRevision conflicts for both operations: the
   error data is {reason: readStateConflict, readState: current}
   and neither the marker nor the revision changes. *)
let read_state_conflict ~expected_revision ~current_revision =
  expected_revision <> current_revision

let read_state_conflict_error = (-32600, "read state changed")
let read_state_conflict_reason = "readStateConflict"

(* Reverting the unread turn retires the receipt: first_unread
   clears and the revision changes. *)
let read_state_after_revert = Read
let read_state_revert_changes_revision = true

(* ---------- remote (non-local) thread store ---------- *)

(* Without sqlite state, section management is -32601
   "{method} is unavailable without sqlite state"; attachment
   management on an unsupported store is -32601 "{method} is
   not supported by the configured thread store"; attached
   threads require store-owned persistence (-32601, message
   contains "attached threads") and write nothing locally. *)
let section_unavailable_error method_name =
  (-32601, method_name ^ " is unavailable without sqlite state")

let attachment_unsupported_error method_name =
  (-32601, method_name ^ " is not supported by the configured thread store")

let attached_threads_error_code = -32601
let attached_threads_error_contains = "attached threads"
let non_local_writes_local_persistence = false

(* Without history-list support, thread/start defaults to legacy
   and explicit paginated history is rejected -32600. *)
let start_default_history_mode ~list_support =
  if list_support then "paginated" else "legacy"

let paginated_without_list_support_error =
  ( -32600,
    "paginated threads require thread/turns/list and \
     thread/items/list support" )

(* A repeated listing cursor is an internal error, not a loop. *)
let repeated_cursor_error =
  (-32603, "thread listing returned a repeated cursor")

(* Reading a loaded ephemeral thread skips the stored lookup:
   the store read count does not move. *)
let ephemeral_read_stored_lookups = 0

(* Delete against a non-local store routes through the store
   (create 2, list 1, delete 2, appends and flushes happen),
   thread path stays null and no local persistence artifacts
   appear. *)
let non_local_delete_calls = (2, 1, 2)
let non_local_thread_path = None
let non_local_append_and_flush = true

(* Cold resume rechecks non-local history after config load:
   exactly two extra history reads per attempt. *)
let cold_resume_extra_history_reads = 2
