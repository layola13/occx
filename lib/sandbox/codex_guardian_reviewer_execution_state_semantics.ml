(* Completeness deepening round 23 (sandbox): guardian-reviewer
   execution + conversation + review-state bodies (2026-12-25).

   Census at 2eede08c vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified); a non-test function-name sweep over the
   sandbox-adjacent crates (separate *_tests.rs files excluded)
   found ext/guardian-reviewer/src/execution.rs (209 lines),
   conversation.rs (103) and review_state.rs (213) production
   bodies named by no sandbox module.  This module transcribes
   them semantic 1:1 under upstream names: submit_turn, next_event,
   admit_context, interrupt, retry_at (ReviewerRuntime trait as a
   record of host thunks), start_review_turn,
   wait_for_guardian_review, event_matches_turn,
   interrupt_and_drain_turn; ConversationCheckpoint::history,
   ConversationState::default/from/cursor/completed_review_count/
   reset_transcript/admit_transcript/complete_review/
   commit_snapshot/checkpoint_with/snapshot/take_history;
   GuardianReviewState::transcript_mode/record_transcript/
   for_session/commit_snapshot/fork_snapshot/fork_history and
   admit_node_repl_evidence.

   Host effects (runtime submit/event stream/interrupt/retry_at,
   deadline and cancellation futures, analytics sink, history
   capture) enter as injected inputs at the upstream call
   boundary; submission classification and wording, the wait loop
   event matching/admission/terminal mapping, disposition rules,
   drain order, checkpoint bookkeeping, fork/session selection
   and node-repl evidence admission execute for real.  The
   tokio::select! races are modelled by injected fired-flags
   polled in declaration order (deadline, work/event, cancel for
   run_before_review_deadline; timeout, cancel, event in the wait
   loop) before consuming the next event each iteration; the 5s
   drain timeout is an injected fired-flag.  No platform arms
   (platform_verified = false per convention).  Approximations
   registered: Event/EventMsg/InitialHistory/RolloutItem/
   CodexErrorInfo/Instant are projections (only the fields these
   bodies inspect); GuardianReviewResponse carries raw text plus
   the deny threshold (assessment parsing lives in
   Codex_guardian_review); anyhow errors are strings, with the
   submission Debug rendering modelled for the not-started
   wording.  ococ overlap registered only: no ococ guardian
   reviewer execution or conversation state. *)

let platform_verified = false
let deepened_count = 27

(* ---- shared projections (outcome.rs / pool.rs / cursor.rs) ---- *)

type transcript_cursor = {
  parent_history_version : int;
  transcript_entry_count : int;
}

type transcript_mode = Full | Delta of transcript_cursor

type session_disposition = Reusable | Rollback | Discard

type guardian_review_response = {
  raw : string;
  deny_threshold_basis_points : int option;
}

let guardian_review_response_new raw deny_threshold_basis_points =
  { raw; deny_threshold_basis_points }

type guardian_review_session_outcome =
  | Completed of (guardian_review_response option, string) result
  | Prompt_build_failed of string
  | Input_budget_exceeded
  | Session_failed of {
      error : string;
      error_info : string option;
      retry_at : int option; (* Instant projection: epoch ms *)
    }
  | Timed_out
  | Aborted
  | Stale_authorization

type turn_input_submission =
  | Accepted
  | Started of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Steered of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Not_submitted of { reason : string }

(* Debug rendering of TurnInputSubmission for the not-started
   wording; uuid Debug is the bare hyphenated form upstream. *)
let turn_input_submission_debug = function
  | Accepted -> "Accepted"
  | Started { turn_id; root_turn_id; user_item_uuid } ->
      Printf.sprintf
        "Started { turn_id: %S, root_turn_id: %S, user_item_uuid: %s }"
        turn_id root_turn_id
        (match user_item_uuid with
         | None -> "None"
         | Some uuid -> Printf.sprintf "Some(%s)" uuid)
  | Steered { turn_id; root_turn_id; user_item_uuid } ->
      Printf.sprintf
        "Steered { turn_id: %S, root_turn_id: %S, user_item_uuid: %s }"
        turn_id root_turn_id
        (match user_item_uuid with
         | None -> "None"
         | Some uuid -> Printf.sprintf "Some(%s)" uuid)
  | Not_submitted { reason } ->
      Printf.sprintf "NotSubmitted { reason: %s }" reason

type error_event = { message : string; codex_error_info : string option }

type turn_complete_event = {
  turn_id : string;
  last_agent_message : string option;
  time_to_first_token_ms : int option;
}

(* RawResponseItem projection: only the message shape
   admit_node_repl_evidence inspects (role + InputText texts). *)
type raw_response_item =
  | Message_item of { role : string; input_texts : string list }
  | Other_item

type event_msg =
  | Item_completed
  | Raw_response_item of raw_response_item
  | Turn_complete of turn_complete_event
  | Error_msg of error_event
  | Turn_aborted of string option
  | Other_msg

type event = { id : string; msg : event_msg }

type analytics_result = { mutable time_to_first_token_ms : int option }

(* ---- execution.rs ---- *)

module Execution = struct
  let guardian_interrupt_drain_timeout_secs = 5

  (* ReviewerRuntime: event reads must be cancellation-safe;
     context admission runs separately after a read so
     cancellation cannot consume an event before the context
     builder has recorded it.  Hosts do not interpret outcomes. *)
  type reviewer_runtime = {
    submit_turn : string -> (turn_input_submission, string) result;
    next_event : unit -> (event, string) result;
    admit_context : event -> unit;
    interrupt : unit -> (unit, string) result;
    retry_at : string -> int option;
  }

  (* run_before_review_deadline race (deadline.rs): deadline,
     work, cancel in declaration order. *)
  let run_before_review_deadline ~deadline_elapsed ~cancelled work =
    if deadline_elapsed then Error Timed_out
    else if cancelled then Error Aborted
    else Ok (work ())

  (* Submit exactly one review turn within the remaining
     deadline.  Only Started yields the turn id; every other
     submission or a submit error is SessionFailed with no
     error_info and no retry_at. *)
  let start_review_turn runtime ~request ~deadline_elapsed ~cancelled =
    match
      run_before_review_deadline ~deadline_elapsed ~cancelled (fun () ->
          runtime.submit_turn request)
    with
    | Error outcome -> Error outcome
    | Ok (Ok (Started { turn_id; _ })) -> Ok turn_id
    | Ok result ->
        Error
          (Session_failed
             { error =
                 (match result with
                  | Ok submission ->
                      Printf.sprintf
                        "guardian review input was not started: %s"
                        (turn_input_submission_debug submission)
                  | Error error -> error);
               error_info = None;
               retry_at = None })

  type review_turn_result = {
    outcome : guardian_review_session_outcome;
    disposition : session_disposition;
    (* A matching TurnComplete supplied authoritative usage. *)
    turn_completed : bool;
  }

  let event_matches_turn event expected_turn_id =
    if event.id <> expected_turn_id then false
    else
      match event.msg with
      | Turn_complete turn_complete -> turn_complete.turn_id = expected_turn_id
      | Turn_aborted turn_id -> turn_id = Some expected_turn_id
      | _ -> true

  (* Interrupt (result ignored), then drain until the matching
     TurnAborted/TurnComplete, admitting every matching event;
     non-matching events are skipped without admission.  A read
     error propagates; the drain timeout wording is verbatim. *)
  let interrupt_and_drain_turn runtime ~expected_turn_id ~drain_timed_out =
    let _ = runtime.interrupt () in
    let rec drain () =
      if drain_timed_out () then
        Error "timed out draining guardian review session after interrupt"
      else
        match runtime.next_event () with
        | Error error -> Error error
        | Ok event ->
            if not (event_matches_turn event expected_turn_id) then drain ()
            else begin
              runtime.admit_context event;
              match event.msg with
              | Turn_aborted _ | Turn_complete _ -> Ok ()
              | _ -> drain ()
            end
    in
    drain ()

  let wait_for_guardian_review runtime ~expected_turn_id ~timeout_fired
      ~cancel_fired ~drain_timed_out ~analytics_result
      ~deny_threshold_basis_points =
    let last_error = ref None in
    let interrupt_disposition () =
      match
        interrupt_and_drain_turn runtime ~expected_turn_id ~drain_timed_out
      with
      | Ok () -> Rollback
      | Error _ -> Discard
    in
    let rec loop () =
      if timeout_fired () then
        { outcome = Timed_out;
          disposition = interrupt_disposition ();
          turn_completed = false }
      else if cancel_fired () then
        { outcome = Aborted;
          disposition = interrupt_disposition ();
          turn_completed = false }
      else
        match runtime.next_event () with
        | Error err ->
            { outcome = Completed (Error err);
              disposition = Discard;
              turn_completed = false }
        | Ok event when not (event_matches_turn event expected_turn_id) ->
            loop ()
        | Ok ({ msg = Item_completed | Raw_response_item _; _ } as event) ->
            runtime.admit_context event;
            loop ()
        | Ok { msg = Turn_complete turn_complete; _ } ->
            analytics_result.time_to_first_token_ms <-
              (match turn_complete.time_to_first_token_ms with
               | Some ms when ms >= 0 -> Some ms
               | _ -> None);
            (match (turn_complete.last_agent_message, !last_error) with
             | None, Some error ->
                 { outcome =
                     Session_failed
                       { error = error.message;
                         error_info = error.codex_error_info;
                         retry_at = runtime.retry_at expected_turn_id };
                   disposition = Reusable;
                   turn_completed = true }
             | last_agent_message, _ ->
                 { outcome =
                     Completed
                       (Ok
                          (Option.map
                             (fun raw ->
                               guardian_review_response_new raw
                                 deny_threshold_basis_points)
                             last_agent_message));
                   disposition = Reusable;
                   turn_completed = true })
        | Ok { msg = Error_msg error; _ } ->
            last_error := Some error;
            loop ()
        | Ok { msg = Turn_aborted _; _ } ->
            { outcome = Aborted; disposition = Rollback; turn_completed = false }
        | Ok _ -> loop ()
    in
    loop ()
end

(* ---- conversation.rs ---- *)

module Conversation = struct
  (* A completed history and the transcript progress that
     produced it. *)
  type 'h checkpoint = {
    history : 'h;
    cursor : transcript_cursor option;
    completed_review_count : int;
  }

  let history (checkpoint : 'h checkpoint) = checkpoint.history

  (* Shared bookkeeping for a host-owned Guardian conversation.
     Hosts serialize reviews and checkpoint commits. *)
  type 'h state = {
    mutable cursor : transcript_cursor option;
    mutable completed_review_count : int;
    mutable checkpoint : 'h checkpoint option;
  }

  let default () =
    { cursor = None; completed_review_count = 0; checkpoint = None }

  (* Restores committed progress and keeps its history available
     for rollback or a fork. *)
  let from_checkpoint (checkpoint : 'h checkpoint) =
    { cursor = checkpoint.cursor;
      completed_review_count = checkpoint.completed_review_count;
      checkpoint = Some checkpoint }

  let cursor state = state.cursor
  let completed_review_count state = state.completed_review_count

  (* Rebuilds the active transcript after compaction.  Forks can
     still use the last committed history; it owns its own cursor
     and is independent of this reset. *)
  let reset_transcript state = state.cursor <- None

  (* Records input retained by the live conversation, even if
     inference failed.  Does not complete a review or change the
     committed fork checkpoint. *)
  let admit_transcript state cursor = state.cursor <- Some cursor

  (* Advances live progress once the host's review completes. *)
  let complete_review state cursor =
    admit_transcript state cursor;
    state.completed_review_count <-
      (if state.completed_review_count = max_int then max_int
       else state.completed_review_count + 1)

  let checkpoint_with state history =
    { history;
      cursor = state.cursor;
      completed_review_count = state.completed_review_count }

  (* Pairs host-supplied history with the current progress for
     subsequent forks. *)
  let commit_snapshot state history =
    state.checkpoint <- Some (checkpoint_with state history)

  let snapshot state = state.checkpoint

  (* Transfers committed history to its exclusive owner, leaving
     progress unchanged.  The host must commit a completed
     replacement before this state can be reused. *)
  let take_history state =
    match state.checkpoint with
    | None -> None
    | Some checkpoint ->
        state.checkpoint <- None;
        Some checkpoint.history
end

(* ---- review_state.rs ---- *)

module Review_state = struct
  let guardian_transcript_start = ">>> TRANSCRIPT START\n"
  let guardian_transcript_delta_start = ">>> TRANSCRIPT DELTA START\n"

  (* These histories have independent version counters; a cursor
     must identify its source. *)
  type guardian_transcript_source =
    | Retained
    | Loaded_parent_checkpoint
    (* Assistant delivery can advance without changing the
       transcript cursor. *)
    | Shadow_mail of { review_context_revision : int }

  type pending_node_repl_evidence_admission = {
    turn_id : string;
    response_sequence : int;
  }

  (* InitialHistory projection; RolloutItem as opaque strings. *)
  type initial_history =
    | New
    | Cleared
    | Resumed of string
    | Forked of string list

  (* Host-owned history and admitted evidence used to seed a
     private reviewer fork. *)
  type guardian_review_history = {
    initial_history : initial_history;
    transcript_source : guardian_transcript_source option;
    last_admitted_node_repl_response_sequence : int;
  }

  type guardian_review_fork_snapshot =
    guardian_review_history Conversation.checkpoint

  (* Controls whether selection may reuse a session or must start
     from the parent checkpoint. *)
  type reviewer_selection = Reuse_if_available | Fresh_parent_checkpoint

  type guardian_review_session_kind =
    | Trunk_new
    | Trunk_reused
    | Ephemeral_forked

  (* Requests one bounded restart from the captured parent
     checkpoint when reviewer compaction invalidates the pending
     input.  The flag belongs to this attempt. *)
  type checkpoint_recovery = {
    requested : bool ref;
    history_version : int;
    fresh_parent_checkpoint : bool;
  }

  (* Opaque conversation progress retained while ThreadManager
     starts a reviewer. *)
  type guardian_review_state = {
    conversation : guardian_review_history Conversation.state;
    (* Only the first attempt may use the checkpoint loaded
       without prior reviewer history. *)
    fresh_parent_checkpoint : bool;
    (* The cursor describes evidence admitted before any later
       reviewer compaction. *)
    mutable transcript_history_version : int;
    mutable transcript_source : guardian_transcript_source option;
    mutable last_admitted_node_repl_response_sequence : int;
    mutable pending_node_repl_evidence_admission :
      pending_node_repl_evidence_admission option;
  }

  (* Resume only while the reviewer still has the original
     transcript. *)
  let transcript_mode state ~reviewer_has_full_transcript =
    if not reviewer_has_full_transcript then begin
      Conversation.reset_transcript state.conversation;
      state.transcript_source <- None;
      state.last_admitted_node_repl_response_sequence <- 0
    end;
    match Conversation.cursor state.conversation with
    | None -> Full
    | Some cursor -> Delta cursor

  let record_transcript state ~cursor ~reviewer_version ~source ~completed =
    if completed then Conversation.complete_review state.conversation cursor
    else
      (* A reusable session can retain input even if inference
         fails. *)
      Conversation.admit_transcript state.conversation cursor;
    state.transcript_history_version <- reviewer_version;
    state.transcript_source <- source

  (* Restores fork progress or starts from the captured parent
     checkpoint.  parent_compaction is the compaction
     ResponseItem projection (opaque string). *)
  let for_session ~kind ~snapshot ~reviewer_selection ~parent_compaction =
    let conversation =
      match (snapshot, reviewer_selection) with
      | Some snapshot, Reuse_if_available ->
          Conversation.from_checkpoint snapshot
      | _ -> Conversation.default ()
    in
    let conversation =
      if
        parent_compaction <> None
        && Conversation.cursor conversation = None
      then
        (* A compacted fork has no valid transcript progress.
           Prefer the captured parent checkpoint to its lossy
           reviewer summary. *)
        Conversation.default ()
      else conversation
    in
    let history =
      match kind with
      | Ephemeral_forked -> Conversation.take_history conversation
      (* Replacement trunks keep the checkpoint if their first
         review is invalidated. *)
      | Trunk_new | Trunk_reused ->
          Option.map Conversation.history (Conversation.snapshot conversation)
    in
    let state =
      { conversation;
        fresh_parent_checkpoint =
          history = None && parent_compaction <> None;
        transcript_history_version = 0;
        transcript_source =
          Option.bind history (fun history -> history.transcript_source);
        last_admitted_node_repl_response_sequence =
          (match history with
           | None -> 0
           | Some history ->
               history.last_admitted_node_repl_response_sequence);
        pending_node_repl_evidence_admission = None }
    in
    let initial_history =
      match history with
      | Some history -> Some history.initial_history
      | None ->
          Option.map
            (fun item -> Forked [ item ])
            parent_compaction
    in
    (state, initial_history)

  let fork_history state items =
    { initial_history = Forked items;
      transcript_source = state.transcript_source;
      last_admitted_node_repl_response_sequence =
        state.last_admitted_node_repl_response_sequence }

  (* Publishes captured history after the host's final
     authorization validation. *)
  let commit_snapshot state ~items ~history_version ~checkpoint_recovery =
    (* Forks must not inherit a cursor for evidence the completed
       turn compacted away. *)
    if
      state.transcript_history_version <> history_version
      && checkpoint_recovery <> None
    then begin
      Conversation.reset_transcript state.conversation;
      state.transcript_source <- None;
      state.last_admitted_node_repl_response_sequence <- 0
    end;
    Conversation.commit_snapshot state.conversation (fork_history state items)

  (* Capture a fork without replacing the live reviewer's
     committed checkpoint. *)
  let fork_snapshot state items =
    Conversation.checkpoint_with state.conversation (fork_history state items)

  (* Annotated review inputs are recorded as response items
     without UI turn items.  Both input paths emit this event
     after history admission.  Evidence advances only when the
     pending turn's transcript marker is admitted. *)
  let admit_node_repl_evidence state event =
    match event.msg with
    | Raw_response_item (Message_item { role; input_texts }) ->
        if
          role <> "user"
          || not
               (List.exists
                  (fun text ->
                    text = guardian_transcript_start
                    || text = guardian_transcript_delta_start)
                  input_texts)
        then ()
        else
          (match state.pending_node_repl_evidence_admission with
           | None -> ()
           | Some pending ->
               if event.id = pending.turn_id then begin
                 state.last_admitted_node_repl_response_sequence <-
                   max state.last_admitted_node_repl_response_sequence
                     pending.response_sequence;
                 state.pending_node_repl_evidence_admission <- None
               end)
    | _ -> ()
end
