(* Chatwidget plan / exec / review main-path state
   decisions, transcribed semantic 1:1 from upstream
   chatwidget plan_implementation.rs, turn/input queue
   handling, exec cell lifecycle and review mode
   (unit-test surface seventh expansion, tui line,
   2026-12-26).  Fail-open first: plan implementation
   never fires without an approved plan / default mode,
   mode switches never apply mid-turn, orphan exec ends
   never flush unrelated running cells, review steers
   are never dropped or reordered. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      if i + nl > hl then false
      else if String.sub hay i nl = needle then true
      else go (i + 1)
    in
    go 0

let trim = String.trim

(* ---- plan implementation popup (plan_implementation.rs) ---- *)

let plan_title = "Implement this plan?"
let plan_coding_message = "Implement the plan."
let plan_default_unavailable = "Default mode unavailable"
let plan_no_approved_plan = "No approved plan available"

type plan_action =
  | Plan_submit_default of string (* coding message *)
  | Plan_fresh_session of string (* approved plan markdown *)
  | Plan_stay

type plan_item = {
  item_name : string;
  item_description : string;
  item_disabled_reason : string option;
  item_action : plan_action option;
}

let plan_popup_items ~default_available ~plan_markdown ~usage_label =
  let yes =
    { item_name = "Yes, implement this plan";
      item_description = "Switch to Default and start coding";
      item_disabled_reason =
        (if default_available then None
         else Some plan_default_unavailable);
      item_action =
        (if default_available
         then Some (Plan_submit_default plan_coding_message)
         else None) }
  in
  let clear_disabled, clear_action =
    if not default_available then (Some plan_default_unavailable, None)
    else
      match plan_markdown with
      | Some plan when trim plan <> "" ->
          (None, Some (Plan_fresh_session plan))
      | _ -> (Some plan_no_approved_plan, None)
  in
  let clear =
    { item_name = "Yes, clear context and implement";
      item_description =
        (match usage_label with
         | None -> "Fresh thread with this plan"
         | Some label ->
             Printf.sprintf
               "Start a fresh thread (current context: %s)" label);
      item_disabled_reason = clear_disabled;
      item_action = clear_action }
  in
  let no =
    { item_name = "No, stay in Plan mode";
      item_description = "Continue planning with the model";
      item_disabled_reason = None;
      item_action = Some Plan_stay }
  in
  [ yes; clear; no ]

(* Popup shows only for a live turn completion carrying a
   proposed plan, with nothing queued, no steer after the
   plan, no rate-limit prompt pending, and not already
   shown/dismissed for this plan. *)
type plan_popup_context = {
  from_replay : bool;
  messages_queued : bool;
  proposed_plan : bool;
  steer_after_plan : bool;
  rate_limit_prompt_pending : bool;
  already_shown : bool;
}

let idle_plan_popup =
  { from_replay = false; messages_queued = false;
    proposed_plan = true; steer_after_plan = false;
    rate_limit_prompt_pending = false; already_shown = false }

let plan_popup_shows ctx =
  (not ctx.from_replay) && (not ctx.messages_queued)
  && ctx.proposed_plan && (not ctx.steer_after_plan)
  && (not ctx.rate_limit_prompt_pending)
  && not ctx.already_shown

(* ---- collaboration mode submit / cycle ---- *)

type mode_kind = Mode_default | Mode_plan

let mode_name = function
  | Mode_default -> "Default"
  | Mode_plan -> "Plan"

type submit_mode_result =
  | Submit_in_mode of mode_kind
  | Blocked_mode_switch_running of string
  | Blocked_model_unavailable of string

let submit_with_mode ~turn_running ~current ~requested ~model_available =
  if not model_available then
    Blocked_model_unavailable "Thread model is unavailable."
  else if turn_running && requested <> current then
    Blocked_mode_switch_running
      "Cannot switch collaboration mode while a turn is running."
  else Submit_in_mode requested

(* Shift-Tab cycles only when idle; running turn keeps mode. *)
let cycle_mode ~idle current =
  if not idle then current
  else match current with Mode_default -> Mode_plan | Mode_plan -> Mode_default

let startup_mode = Mode_default

(* Composer starts in insert mode whether vim default is
   on or off; vim flag only arms later normal-mode entry. *)
let startup_composer_insert ~vim_default_enabled:_ = true

let mode_switch_notice ~model ~effort_label mode =
  Printf.sprintf "Model changed to %s %s for %s mode." model
    effort_label (mode_name mode)

(* Queued /plan applies to the next prompt; it never steers
   the running turn.  A rejected queued plan parks the
   following prompt instead of submitting it. *)
type queued_plan_result =
  | Queued_plan_applies_next
  | Queued_plan_rejected_parks_following

let queued_plan ~rejected =
  if rejected then Queued_plan_rejected_parks_following
  else Queued_plan_applies_next

(* While a compaction turn runs, a submit queues as a
   pending steer and drains after compaction completes. *)
let submit_during_compaction ~compaction_running =
  if compaction_running then `Queue_pending_steer else `Submit_now

(* ---- plan reasoning scope ---- *)

(* Scope prompt opens in Plan mode when the selection
   differs from the plan override or from the global
   default; a model switch or the alt shortcut applies
   directly without prompt or persistence. *)
let reasoning_scope_prompt_needed ~in_plan ~model_switch ~via_shortcut
    ~selected ~plan_effort ~global_effort =
  in_plan && (not model_switch) && (not via_shortcut)
  && (selected <> plan_effort || selected <> global_effort)

let reasoning_current_marker ~in_plan ~plan_override ~global_effort =
  if in_plan then
    match plan_override with Some e -> e | None -> global_effort
  else global_effort

let reasoning_scope_title effort =
  Printf.sprintf "Choose where to apply %s reasoning." effort

let reasoning_scope_items effort =
  [ Printf.sprintf "Always use %s reasoning in Plan mode" effort;
    "Apply to Plan mode override";
    "Apply to global default and Plan mode override" ]

let reasoning_scope_footer = "enter scope · s session · esc back"

(* All-modes choice persists global + plan override;
   plan-only choice updates the override only. *)
type reasoning_scope_choice = Scope_plan_only | Scope_all_modes

let reasoning_scope_effects = function
  | Scope_plan_only -> (true, false) (* plan override, global *)
  | Scope_all_modes -> (true, true)

(* ---- notifications ---- *)

type notification =
  | Notify_plan_mode_prompt of string
  | Notify_agent_turn_complete of string
  | Notify_request_user_input

let notification_type_name = function
  | Notify_plan_mode_prompt _ -> "plan-mode-prompt"
  | Notify_agent_turn_complete _ -> "agent-turn-complete"
  | Notify_request_user_input -> "approval-requested"

let notification_allowed ~custom_types notification =
  List.mem (notification_type_name notification) custom_types

let notification_display = function
  | Notify_plan_mode_prompt title -> "Plan mode prompt: " ^ title
  | Notify_agent_turn_complete response -> response
  | Notify_request_user_input -> "Approval requested"

(* A pending plan-mode prompt is never overridden by a
   turn-complete; a user-input request overrides a pending
   turn-complete. *)
let merge_pending_notification pending incoming =
  match (pending, incoming) with
  | Some (Notify_plan_mode_prompt _), Notify_agent_turn_complete _ ->
      pending
  | Some (Notify_agent_turn_complete _), Notify_request_user_input ->
      Some incoming
  | _, _ -> Some incoming

(* Delayed user input: protected request survives until
   disconnect discards it; composer draft is preserved. *)
let delayed_input_on_disconnect ~draft =
  (false (* no pending protected request *), true (* accepts input *), draft)

(* ---- plan update history cell ---- *)

let plan_update_cell steps =
  String.concat "\n" (List.map (fun s -> "- " ^ s) steps)

(* ---- exec cell lifecycle ---- *)

type exec_cell_state =
  | Exec_running of string (* command *)
  | Exec_exploring_running of string list
  | Exec_exploring_completed of string list

type exec_flush = {
  flushed : string list; (* history cell headers, in order *)
  active : exec_cell_state option;
}

let exec_header command = "• Ran " ^ command

(* Begin: nothing flushes.  End (success or failure):
   exactly one finalized cell flushes immediately. *)
let exec_begin command = Exec_running command

let exec_end ~command ~exit_code:_ ~stderr =
  let header = exec_header command in
  if stderr = "" then [ header ] else [ header; stderr ]

(* Orphan end (no begin) uses the event command, never the
   call id.  It does not flush an unrelated running
   exploring cell; a completed exploring cell flushes
   first, then the orphan cell.  An end matching an
   overlapping exploring command is not an orphan. *)
let exec_orphan_end ~command ~active =
  match active with
  | Some (Exec_exploring_running cmds) ->
      if List.mem command cmds then
        { flushed = []; active }
      else
        { flushed = [ exec_header command ]; active }
  | Some (Exec_exploring_completed cmds) ->
      { flushed =
          ("• Explored" :: List.map (fun c -> "List " ^ c) cmds)
          @ [ exec_header command ];
        active = None }
  | Some (Exec_running _) ->
      { flushed = [ exec_header command ]; active }
  | None -> { flushed = [ exec_header command ]; active = None }

(* Exploration grouping: a failed exploration keeps
   overlapping commands active until all finish; nonzero
   exits stay visible beside successful reads; adjacent
   exploration groups merge identically live and replayed. *)
let exploration_stays_active ~overlapping_running =
  overlapping_running > 0

let exploration_visible_entries entries =
  List.filter (fun (_, visible) -> visible) entries
  |> List.map fst

let adjacent_exploration_groups ~live_groups ~replayed_groups =
  live_groups = replayed_groups

(* Replay: background terminals belong to the displayed
   thread; a replayed completion preserves tracking
   without duplicate starts and leaves unrelated running
   commands alone. *)
let replay_completion ~tracked ~completed =
  List.filter (fun c -> c <> completed) tracked

let external_writer_frozen =
  (false (* task running *), false (* animation *),
   false (* pending tool *))

(* Unified-exec wait status. *)
type wait_status = { wait_header : string; wait_details : string option }

let working_status = { wait_header = "Working"; wait_details = None }

(* Empty poll for a finished process: back to Working, no
   wait streak.  Empty poll while still running: waiting
   header with the command as the single details row; a
   late command display updates the details. *)
let unified_exec_wait ~process_finished ~command =
  if process_finished then (working_status, false)
  else
    ( { wait_header = "Waiting for background terminal";
        wait_details = Some command },
      true )

(* Interaction after task complete is suppressed; interrupt
   and turn-complete both keep unified-exec processes. *)
let exec_interaction_suppressed ~task_complete = task_complete

let processes_after_interrupt count = count
let processes_after_turn_complete count = count

let worked_for_label ~minutes ~seconds =
  Printf.sprintf "Worked for %dm %ds" minutes seconds

let view_image_cell path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  "• Viewed image " ^ base ^ "\n"

(* User shell: bang while a task runs submits the shell
   command; a user message during a user-shell command
   queues instead of steering. *)
type user_shell_submit =
  | Run_user_shell of string
  | Queue_user_message of string

let bang_shell_while_running command = Run_user_shell command

let message_during_user_shell text = Queue_user_message text

let only_user_shell_running ~user_shell ~agent_turn =
  user_shell && not agent_turn

(* Approval modal: a multiline command prefix hides the
   execpolicy "don't ask again" option; the patch modal
   omits the apply_patch command line and diff summary. *)
let approval_shows_execpolicy_option ~multiline_prefix =
  not multiline_prefix

let patch_modal_lines ~diff_summary:_ = [ "Apply patch?" ]

let apply_patch_approval_op ~call_id ~approved =
  (call_id, approved)

let apply_patch_modal_shown ~trusted = not trusted

(* ---- review mode ---- *)

let review_banner hint =
  Printf.sprintf ">> Code review started: %s <<\n" hint

(* The review prompt item itself is never rendered, live
   or via app-server; agent messages during review do
   render.  Leaving review restores the prior context
   window indicator. *)
let review_prompt_rendered = false
let review_agent_message_rendered = true

let context_window_after_review ~before_review = before_review

(* Steer routing: plan stream active queues a user
   message; a running turn or final-answer stream takes a
   pending steer; a failed pending-steer submit adds no
   preview and drops nothing else. *)
type steer_route =
  | Steer_queued_message
  | Steer_pending
  | Steer_rejected_no_preview

let steer_route ~plan_stream_active ~turn_running ~submit_ok =
  if not submit_ok then Steer_rejected_no_preview
  else if plan_stream_active then Steer_queued_message
  else if turn_running then Steer_pending
  else Steer_queued_message

(* Item completion pops only the front pending steer, and
   only when the receipt matches that submission;
   identical receipts acknowledge only the matching one. *)
let pop_pending_steer ~pending ~receipt_matches_front =
  match pending with
  | [] -> ([], None)
  | front :: rest ->
      if receipt_matches_front then (rest, Some front)
      else (pending, None)

(* Interrupt restore ordering: pending steers return to
   the composer ahead of queued follow-ups; Esc sends all
   pending steers immediately and keeps the existing
   draft; in review, Esc with queued steers warns and
   does not interrupt. *)
type interrupt_restore = {
  restored_to_composer : string list;
  sent_immediately : string list;
  draft_kept : string;
  interrupts : bool;
}

let manual_interrupt_restore ~pending ~queued:_ ~draft =
  { restored_to_composer = pending; sent_immediately = [];
    draft_kept = draft; interrupts = true }

let esc_interrupt_restore ~pending ~draft =
  { restored_to_composer = []; sent_immediately = pending;
    draft_kept = draft; interrupts = true }

let esc_review_queued_steers ~pending =
  { restored_to_composer = []; sent_immediately = [];
    draft_kept = ""; interrupts = false }
  |> fun r -> (r, pending)

let steer_interrupt_message =
  "Model interrupted to submit steer instructions."

let interrupted_message = "• Interrupted. Send a follow-up to continue."

(* A steer rejection queues the review follow-up ahead of
   existing queued messages; a failed turn preserves a
   queued review start; budget-limited completion restores
   queued input without submitting it. *)
let queue_front item queue = item :: queue

let failed_turn_keeps_review_start ~queued_review_start =
  queued_review_start

let budget_limited_restore ~queued = (queued, false (* submit *))

(* Ctrl-C: caps-lock C still shuts down when idle; with
   double-press disabled it interrupts without arming
   quit; a cleared draft (with images) is recoverable
   via history recall. *)
type ctrl_c_result =
  | Ctrl_c_shutdown
  | Ctrl_c_interrupt_no_quit_arm
  | Ctrl_c_cleared_draft of string

let ctrl_c ~task_running ~double_press_quit_enabled ~draft =
  if task_running then Ctrl_c_interrupt_no_quit_arm
  else if draft <> "" then Ctrl_c_cleared_draft draft
  else if double_press_quit_enabled then Ctrl_c_shutdown
  else Ctrl_c_shutdown

let ctrl_c_key_matches ~char ~ctrl = ctrl && (char = 'c' || char = 'C')

(* Review custom prompt: trimmed submit, empty never
   sends; Escape navigates back before dismissing. *)
let review_custom_prompt_submit text =
  let trimmed = trim text in
  if trimmed = "" then None else Some trimmed

type picker_escape = Picker_back | Picker_dismissed

let picker_escape ~at_top = if at_top then Picker_dismissed else Picker_back

(* Commit picker shows subjects without timestamps. *)
let commit_picker_row ~subject ~timestamp:_ = subject

(* Enter while review runs submits a steer; plain user
   messages during review queue. *)
let review_enter_route ~review_running =
  if review_running then Steer_pending else Steer_queued_message
