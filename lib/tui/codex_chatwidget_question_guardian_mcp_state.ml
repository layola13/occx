(* Chatwidget question delivery, guardian review and MCP
   startup decision state (unit-test surface, eighth
   expansion, tui line 2026-12-26).  Semantic 1:1 over
   upstream chatwidget/tests/{questions_tests,
   question_turn_end_tests, question_notifications_tests,
   guardian, mcp_startup}.rs at 52baeae; form not copied.
   Fail-closed first: an unavailable/blocked/disconnected
   send keeps the answer (skip stays available only when
   delivery is enabled), blank answers never submit,
   oversized replies (JSON-escaped length counts) are
   rejected whole, question titles never attach skills,
   a recalled empty-title answer can never queue a
   command, blocked/archived views never recall over a
   draft, guardian approval is silent while denial and
   timeout surface, and pending MCP startup neither
   blocks ordinary queued input nor unblocks foreground
   review/shell/compaction work.  ococ overlap registered
   only (tui_dialog editor overlay, permission gate);
   no replacement. *)

(* ---- async question answer delivery ---- *)

let max_user_input_text_chars = 1 lsl 20

let answer_too_long_message =
  "Answer too long; shorten it before sending"

(* JSON escaping counts toward the reply limit: a quote
   or backslash costs two chars in the rendered reply,
   control chars six (\uXXXX). *)
let json_escaped_length text =
  let n = ref 0 in
  String.iter
    (fun c ->
      n :=
        !n
        +
        match c with
        | '"' | '\\' | '\n' | '\r' | '\t' -> 2
        | c when Char.code c < 0x20 -> 6
        | _ -> 1)
    text;
  !n

let reply_too_long rendered_chars =
  rendered_chars > max_user_input_text_chars

type answer_outcome =
  | Keep_answer (* unavailable: nothing sent, draft kept *)
  | Reject_blank
  | Reject_too_long of string
  | Send_answer
  | Queue_answer

let is_blank text =
  Codex_markdown_table_render.trim_whitespace text = ""

let answer_submit ~text ~rendered_chars ~blocks_direct_input
    ~disconnected ~delivery_enabled ~queue_intent =
  if is_blank text then Reject_blank
  else if reply_too_long rendered_chars then
    Reject_too_long answer_too_long_message
  else if blocks_direct_input || disconnected || not delivery_enabled
  then Keep_answer
  else if queue_intent then Queue_answer
  else Send_answer

type skip_outcome =
  | Keep_questions
  | Clear_without_op (* explicit skip, no earlier drafts *)
  | Skip_and_send_earlier
  | Skip_and_queue_earlier

(* Explicit skip is allowed on a blank page, but obeys
   the same send lock: disconnected or delivery-disabled
   keeps every question; earlier nonempty drafts are
   delivered (sent or queued per intent), never dropped. *)
let skip_submit ~has_earlier_drafts ~disconnected ~delivery_enabled
    ~queue_intent =
  if disconnected || not delivery_enabled then Keep_questions
  else if not has_earlier_drafts then Clear_without_op
  else if queue_intent then Skip_and_queue_earlier
  else Skip_and_send_earlier

let skip_hint ~queue_intent =
  if queue_intent then "skip and queue" else "skip and send"

let enter_hint ~is_last_page ~queue_intent =
  if not is_last_page then "enter next"
  else if queue_intent then "enter queue"
  else "enter send"

(* A key press (or repeat) before the next page has
   painted cannot consume/authorize that unseen page. *)
let key_consumes_page ~kind ~painted_since_last_press =
  kind = `Press && painted_since_last_press

(* The queue key while a turn runs only records queue
   intent; it never steers the running turn.  Enter then
   delivers the queued answers trimmed, in page order. *)
let queue_key_outcome ~turn_running =
  if turn_running then `Record_queue_intent_only else `Queue_now

let display_reply title answer = "> " ^ title ^ "\n\n" ^ answer

let display_replies replies =
  String.concat "\n\n"
    (List.map (fun (t, a) -> display_reply t a) replies)

(* Reconfirming or skipping a queued page clears its
   queue intent, so the final delivery sends (not queues)
   exactly the reconfirmed pages. *)
let reconfirm_clears_queue_intent ~was_queued ~action =
  was_queued && (action = `Reconfirm || action = `Skip)

(* Choice keys: a digit selects that option (moving back
   to it updates the saved choice without advancing);
   a leading letter starts freeform text, so j/k typed
   answers are text, not navigation. *)
type choice_key = Select_option of int | Freeform_text of char

let choice_key c =
  if c >= '1' && c <= '9' then Select_option (Char.code c - Char.code '0')
  else Freeform_text c

(* ---- what clears unanswered questions ---- *)

type follow_up =
  | Ordinary_accepted
  | Queued_prompt_starts
  | Local_shell_command
  | Slash_plan_prompt
  | Mode_prompt
  | Review_accepted
  | Review_rejected
  | Queued_model_slash_prompt
  | Queued_local_slash_command
  | Rejected_literal_prompt
  | Blocked_follow_up

(* Only an accepted ordinary/model-bound input consumes
   unanswered questions; local shell/slash work and every
   rejected or blocked input preserve them. *)
let clears_questions = function
  | Ordinary_accepted | Queued_prompt_starts | Slash_plan_prompt
  | Mode_prompt | Review_accepted | Queued_model_slash_prompt -> true
  | Local_shell_command | Review_rejected | Queued_local_slash_command
  | Rejected_literal_prompt | Blocked_follow_up -> false

(* A queued question answer preserves other questions on
   delivery; only its own ids settle.  Remote dismissal
   likewise removes only its question and never renumbers
   the survivor's identity. *)
let settle_questions pending_ids settled_ids =
  List.filter (fun id -> not (List.mem id settled_ids)) pending_ids

(* Cleared message ids stay cleared: re-adding the same
   batch adds nothing, a new batch still arrives. *)
let add_batch ~seen_ids ~message_id ~count =
  if List.mem message_id seen_ids then 0 else count

(* ---- skills / command safety ---- *)

(* Question titles never attach skills on send,
   completion or recall; only the answer text may, and an
   ambiguous duplicate skill selection keeps the exact
   selected path. *)
let title_attaches_skill _title = false

let answer_skill_path ~selected_path ~duplicate_paths =
  ignore duplicate_paths;
  selected_path

(* A recalled answer with an empty title queues as plain
   text, never as a slash command, even if the answer
   itself is "/compact". *)
type queued_action = Plain | Parse_slash

let recalled_question_action ~title:_ = Plain

let recalled_question_text ~title ~answer =
  if title = "" then "> \n\n" ^ answer
  else "> Re: " ^ title ^ "\n\n" ^ answer

(* ---- blocked / archived views ---- *)

type view_block =
  | Parent_owned
  | Archived
  | Fork_in_progress
  | Input_disabled
  | Provider_error
  | Unblocked

(* Blocked questions never recall over a draft, do not
   show the editor, and do not claim the blocked program
   status; archived view collapses and disables delivery
   but retains answers. *)
let can_recall_questions = function Unblocked -> true | _ -> false

let question_program_status_blocked = function
  | Unblocked -> true
  | _ -> false

let archived_delivery_enabled = false
let archived_retains_answers = true
let archived_collapsed = true

(* Expanded questions yield the mouse to the terminal
   for links only on the owned screen. *)
let mouse_yielded ~expanded ~owned_screen ~modal_active =
  expanded && owned_screen && not modal_active

(* ---- notifications ---- *)

type notification_settings =
  | Notifications_enabled of bool
  | Notifications_custom of string list

let async_question_notification_allowed = function
  | Notifications_enabled enabled -> enabled
  | Notifications_custom kinds -> List.mem "async-question" kinds

(* Live arrival notifies once (replay never, duplicates
   after clearing never) and takes priority over a turn
   completion notice; empty batches never notify. *)
let notification_title titles =
  match titles with
  | [] -> None
  | [ title ]
    when Codex_markdown_table_render.trim_whitespace title <> "" ->
      Some
        ("Question: "
        ^ Codex_async_question_state.truncate_text
            (Codex_markdown_table_render.trim_whitespace title)
            30)
  | [ _ ] -> Some "Question: Question requested"
  | titles ->
      Some
        (Printf.sprintf "Question: %d questions requested"
           (List.length titles))

let notify_on_arrival ~from_replay ~already_seen ~titles ~settings =
  if from_replay || already_seen || titles = [] then None
  else if not (async_question_notification_allowed settings) then None
  else notification_title titles

type turn_end_status = Completed | Interrupted | Failed

(* The question notification expires at turn end; a
   completed turn replaces it with the completion notice,
   interrupted/failed leave none.  Unanswered count is 0
   in every arm. *)
let notification_after_turn_end = function
  | Completed -> Some "Agent turn complete"
  | Interrupted | Failed -> None

(* ---- turn-end draft handling ---- *)

(* Unsubmitted question text never merges into the main
   draft; collapsed drafts are kept only on success;
   interrupt restores only queued input + main draft. *)
let turn_end_merges_question_into_main_draft = false
let collapsed_drafts_kept ~success = success

let interrupt_restore_order =
  [ "pending steer"; "queued prompt"; "main draft" ]

(* Only a terminal error for the replayed turn itself
   retires its draft; an older completion cannot displace
   an active/completed draft, and a delayed live failure
   or interruption leaves the current question alone. *)
let retires_replayed_draft ~terminal_error ~same_turn =
  terminal_error && same_turn

let older_completion_displaces_draft = false
let delayed_failure_touches_current_question = false
let replayed_idle_preserves_draft = true
let completed_draft_kept_until_superseded = true

(* Completion needs a redraw before "next" becomes
   "send"; a completed question still submits a tagged
   reply. *)
let next_becomes_send ~redrawn_since_completion = redrawn_since_completion
let completed_question_submits_tagged_reply = true

(* ---- receipts, retries, recovery ---- *)

(* A remote receipt for a later page cannot turn the
   visible "next" into "send". *)
let receipt_changes_visible_enter ~receipt_page ~visible_page =
  ignore (receipt_page, visible_page);
  false

(* Another client's receipt does not confirm our
   submission: the held follow-up is released only by our
   own echo, exactly one follow-up. *)
let releases_follow_up ~own_echo ~other_client_receipt =
  own_echo && not other_client_receipt

(* Interrupt restores only unanswered pages; a settled
   answer's retry leaves follow-ups queued; retried
   answers keep separate envelopes and original order. *)
let interrupt_restores ~answered ~unanswered =
  ignore answered;
  unanswered

let settled_retry_drains_follow_ups = false
let retried_envelopes_preserve_order = true

(* Distinct replies with identical text both render; the
   same reply id twice renders once. *)
let rendered_reply_count ids =
  List.length
    (List.fold_left
       (fun acc id -> if List.mem id acc then acc else acc @ [ id ])
       [] ids)

(* Reconnect preserves the buffered answer source and
   delivery state; recovered input stays paused until
   the user elects to retry. *)
type recovered_delivery = Unsent | Unconfirmed of string

let recovered_delivery ~reconnect_pending ~client_id =
  if reconnect_pending then Unconfirmed client_id else Unsent

let recovered_queue_autosends = false
let recovered_source_is_question_answer = true

(* Drafts survive navigation and snapshot replay; replay
   of the question item itself does not recreate the
   editor, a live completion does. *)
let replay_recreates_editor ~from_replay = not from_replay
let drafts_survive_navigation = true

(* ---- guardian review ---- *)

type guardian_outcome = Approved | Denied | Timed_out

(* Approval (incl. request-permissions) clears review
   status silently with no history cell; denial and
   timeout render a warning + the denied/timed-out
   request and record a recent denial.  Write-stdin
   denial preserves the child action subject. *)
let guardian_history_cell = function
  | Approved -> `None
  | Denied -> `Warning_and_denied_request
  | Timed_out -> `Warning_and_timed_out_request

let guardian_records_recent_denial = function
  | Denied -> true
  | Approved | Timed_out -> false

let guardian_status_after ~remaining_reviews =
  if remaining_reviews > 0 then "Reviewing approval request"
  else "Working"

let guardian_write_stdin_denial_preserves_child = true

(* Approving a stored denial emits the structured op
   exactly once (the entry is taken); prompt revert
   discards denial actions without emitting. *)
let approve_denial_emits_once ~already_taken = not already_taken
let prompt_revert_emits_denial_action = false

(* Cleanup drops stale reviews and restores the MCP
   startup status underneath; parallel reviews keep the
   remaining review visible after one denial. *)
let guardian_cleanup_restores_mcp_status = true
let parallel_remaining_review_visible ~remaining = remaining > 0

(* ---- MCP startup ---- *)

(* Status for another thread is ignored entirely. *)
let mcp_status_applies ~event_thread ~current_thread =
  event_thread = current_thread

(* Same-round duplicate failure warnings dedupe; warning
   identity survives resume and task switch. *)
let mcp_warning_deduped ~same_round ~same_identity =
  same_round && same_identity

let mcp_warning_identity_survives_resume = true

(* Startup completion never clears a running task; the
   header returns to Working and the indicator shows. *)
let mcp_complete_clears_running_task = false
let mcp_complete_preserves_review_status = true
let mcp_failure_restores_running_header = "Working"

(* Plan-stream status suppression survives MCP updates;
   turn start preserves an active startup header but
   replaces an idle completed one. *)
let mcp_update_breaks_plan_suppression = false

let turn_start_header ~startup_active =
  if startup_active then `Keep_mcp_header else `Working

(* Pending startup does not block ordinary queued
   follow-up, queued slash dispatch or queued compaction,
   and review may open/submit during startup; but it does
   not unblock foreground review/shell/compaction work,
   nor drain a follow-up before review starts.  Drafts
   are preserved when foreground work is pending. *)
type mcp_pending_work =
  | Queued_follow_up
  | Queued_slash
  | Queued_compaction
  | Open_review
  | Inline_review_submit
  | Foreground_review
  | Foreground_shell
  | Foreground_compaction
  | Drain_before_review_starts

let mcp_pending_allows = function
  | Queued_follow_up | Queued_slash | Queued_compaction | Open_review
  | Inline_review_submit -> true
  | Foreground_review | Foreground_shell | Foreground_compaction
  | Drain_before_review_starts -> false

let mcp_review_preserves_draft ~foreground_pending = foreground_pending

(* Lag settlement: explicit cancellations are reported,
   failures after lag warn (incomplete, not interrupted),
   an identical reported failure is rechecked after lag,
   late/completed failures do not reopen or carry into
   the next round, and the next reported start
   reactivates progress.  Settling without starting
   updates still reports the failure once. *)
type mcp_lag_event =
  | Explicit_cancellation
  | Failure_after_lag
  | Identical_failure_recheck
  | Cancellation_after_lag
  | Settle_without_starting
  | Late_failure_next_round
  | Completed_failure_next_round
  | Next_reported_start

let mcp_lag_outcome = function
  | Explicit_cancellation -> `Report_cancelled
  | Failure_after_lag -> `Warn_incomplete_not_interrupted
  | Identical_failure_recheck -> `Report_again
  | Cancellation_after_lag -> `Report_cancelled
  | Settle_without_starting -> `Report_failure_once_then_idle
  | Late_failure_next_round -> `Ignore_no_reopen
  | Completed_failure_next_round -> `No_carry_over
  | Next_reported_start -> `Reactivate_progress

(* Disconnect drops stale MCP activity but keeps an
   active turn busy. *)
let disconnect_task_running ~turn_active = turn_active

(* Apps readiness retries an in-flight installed-mention
   lookup instead of dropping it. *)
let mcp_apps_readiness_retries_lookup ~in_flight = in_flight
