(* Connect the retained question editor to ordinary input
   delivery and queue navigation.  Only an accepted local
   send or queue operation consumes an asynchronous answer.
   Upstream: codex-rs/tui/src/chatwidget/questions.rs at
   52baeae, whole body (19 residual declarations):
   RecoveredAnswers and every ChatWidget method incl.
   mouse_capture.  The bottom-pane question editor and the
   input queue are explicit state records; widget side
   effects are returned as ordered effects.
   ococ overlap: lib/tui_dialog.ml editor-overlay shape. *)

type recovered_answers = Prune_settled | Review_unresolved

type mouse_capture = Disabled | Inherit

type question = { title : string }

type submission = {
  text : string;
  queued : bool;
  question_ids : string list;
}

(* bottom_pane QuestionState / editor surface used here. *)
type question_state = {
  mutable async_turn_id : string option;
  mutable async_turn_started_at : int option;
  mutable pending_ids : string list;
}

type question_editor = {
  mutable expanded : bool;
  mutable editor_turn_id : string option;
  mutable unanswered : string list;
  mutable editor_submission : submission option;
  mutable drafts : string list;
  (* prune_settled_answers: rewrite the answer text in
     place, report whether every question it covered is
     settled. *)
  prune_settled_answers : string ref -> bool;
  handles_key_as_editing : key_event -> bool;
  skip_would_submit : unit -> bool;
  navigate : bool -> bool;
  turn_completed : string -> bool;
}

and key_event = {
  code : key_code;
  kind : key_kind;
  ctrl : bool;
}

and key_code = Esc | Char of char | Other_key
and key_kind = Press | Repeat | Release

type message_source = Question_answer | Other_source
type message_delivery = Unsent | Sent

type queued_message = {
  mutable text : string;
  source : message_source;
  delivery : message_delivery;
  unconfirmed : bool;
  history_record : string option;
}

type input_queue = {
  mutable queued_user_messages : queued_message list;
  mutable rejected_steers_queue : queued_message list;
  mutable rejected_steer_sources : message_source list;
  mutable recovered_answers : bool;
  mutable recovered_queue : bool;
  mutable pending_steers : string list;
  mutable user_turn_pending_start : bool;
  submissions_paused : bool;
}

type notification = Async_question of string | Other_notification

type host = {
  blocks_direct_input : bool;
  fork_in_progress : bool;
  blocked_thread_view : bool;
  question_input_enabled : bool;
  has_active_modal : bool;
  has_active_view : bool;
  no_modal_or_popup_active : bool;
  last_turn_id : string option;
  mutable pending_notification : notification option;
  mutable key_chord_reset_requested : bool;
  protects_cloud_draft : bool;
  cloud_input_waiting : bool;
  plan_streaming_in_tui : bool;
  persistent_turn : bool;
  agent_turn_running : bool;
  only_user_shell_commands_running : bool;
  read_only_history : bool;
  has_misalignment_policy_violation : bool;
  question_esc_back : bool;
  block_recovered_recall : bool;
  thread_stream_disconnected : bool;
  edit_queued_message_pressed : key_event -> bool;
  prompt_stack_back_pressed : key_event -> bool;
  skip_question_pressed : key_event -> bool;
  interrupt_turn_pressed : key_event -> bool;
  mutable question_turn :
    Codex_turn_lifecycle_state.question_turn option;
}

type effect =
  | Request_redraw
  | Refresh_pending_input_preview
  | Clear_pending_questions
  | Notify of notification
  | Append_question_drafts of string list
  | Restore_questions of question_state option
  | On_ctrl_c
  | Pause_active_goal_for_interrupt
  | Bottom_pane_handle_key of key_event
  | Add_error_message of string
  | Queue_question_answer of string
  | Submit_question_answer of string
  | Restore_composer_state
  | Pop_latest_queued_composer_state

let parent_owned_input_message =
  "This sub-agent is controlled by its parent. Direct input is disabled."

let can_show_question_editor host =
  (not host.blocks_direct_input) && (not host.fork_in_progress)
  && not host.blocked_thread_view && host.question_input_enabled

let mouse_capture host editor ~owned_screen =
  if
    owned_screen && not host.has_active_modal
    &&
    (match editor with Some q -> q.expanded | None -> false)
  then Disabled
  else Inherit

let owns_questions host editor turn_id =
  let owner =
    match editor with
    | Some q -> (
        match q.editor_turn_id with
        | Some _ as id -> id
        | None -> host.last_turn_id)
    | None -> host.last_turn_id
  in
  match owner with None -> true | Some owner -> owner = turn_id

let clear_question_notification host =
  match host.pending_notification with
  | Some (Async_question _) -> host.pending_notification <- None
  | _ -> ()

let finish_async_questions host editor turn_id =
  clear_question_notification host;
  match editor with
  | Some questions ->
      if questions.turn_completed turn_id then
        host.key_chord_reset_requested <- true;
      [ Request_redraw ]
  | None -> []

let retire_questions host =
  clear_question_notification host;
  [ Clear_pending_questions; Refresh_pending_input_preview ]

let has_queued_question_answer queue =
  List.exists
    (fun m -> m.source = Question_answer)
    queue.queued_user_messages
  || List.mem Question_answer queue.rejected_steer_sources

let needs_question_answer_history editor queue =
  (match editor with Some q -> q.unanswered <> [] | None -> false)
  || has_queued_question_answer queue

let capture_questions host editor =
  match editor with
  | None -> None
  | Some editor ->
      let saved =
        { async_turn_id =
            (match editor.editor_turn_id with
             | Some _ as id -> id
             | None -> host.last_turn_id);
          async_turn_started_at = None;
          pending_ids = editor.unanswered }
      in
      saved.async_turn_started_at <-
        (match host.question_turn with
         | Some turn
           when Some turn.Codex_turn_lifecycle_state.q_id
                = saved.async_turn_id ->
             turn.q_started_at
         | _ -> None);
      Some saved

(* A rebuilt widget may have only the owner's completion,
   with no start or matching history row.  Follow that turn
   until replay proves otherwise. *)
let seed_question_owner host saved =
  match saved with
  | Some saved -> (
      match saved.async_turn_id with
      | Some id ->
          host.question_turn <-
            Some
              { Codex_turn_lifecycle_state.q_id = id;
                q_started_at = saved.async_turn_started_at;
                q_status = In_progress }
      | None -> ())
  | None -> ()

let restore_question_drafts host queue drafts =
  if drafts <> [] && host.protects_cloud_draft then (
    (* Never append an old answer to the draft being edited
       during Cloud setup. *)
    let answer = String.concat "\n\n" drafts in
    queue.queued_user_messages <-
      queue.queued_user_messages
      @ [ { text = answer; source = Other_source;
            delivery = Unsent; unconfirmed = false;
            history_record = None } ];
    queue.recovered_queue <- true;
    [])
  else [ Append_question_drafts drafts ]

(* user_message_for_restore: the restored draft text is the
   message text (history record only re-wraps elements). *)
let reconcile_recovered_answers host editor queue disposition =
  let review = disposition = Review_unresolved in
  let drafts = ref [] in
  let prune row =
    match editor with
    | None -> false
    | Some editor ->
        let text = ref row.text in
        let answered = editor.prune_settled_answers text in
        row.text <- !text;
        answered
  in
  (* Reverse index order upstream; removal keeps the
     relative order of the survivors. *)
  let kept = ref [] in
  List.iter
    (fun row ->
      if
        row.source <> Question_answer
        || (review && row.delivery <> Unsent)
      then kept := row :: !kept
      else
        let answered = prune row in
        (* A remote answer settles the question, but only
           our own receipt settles delivery. *)
        if (answered || review) && not row.unconfirmed then (
          if not answered then drafts := row.text :: !drafts)
        else kept := row :: !kept)
    (List.rev queue.queued_user_messages);
  queue.queued_user_messages <- List.rev !kept;
  let kept_rejected = ref [] in
  let kept_sources = ref [] in
  List.iter2
    (fun row source ->
      if source <> Question_answer then (
        kept_rejected := row :: !kept_rejected;
        kept_sources := source :: !kept_sources)
      else
        let answered = prune row in
        if answered || review then (
          if not answered then drafts := row.text :: !drafts)
        else (
          kept_rejected := row :: !kept_rejected;
          kept_sources := source :: !kept_sources))
    (List.rev queue.rejected_steers_queue)
    (List.rev queue.rejected_steer_sources);
  queue.rejected_steers_queue <- List.rev !kept_rejected;
  queue.rejected_steer_sources <- List.rev !kept_sources;
  queue.recovered_queue <-
    queue.recovered_queue
    && (queue.queued_user_messages <> []
        || queue.pending_steers <> []);
  (* Preserve queue order in the draft, with previously
     rejected steers first: both passes above collected in
     reverse, so one reversal restores upstream order. *)
  let drafts = List.rev !drafts in
  restore_question_drafts host queue drafts
  @ [ Refresh_pending_input_preview ]

let prune_recovered_answers host editor queue =
  if has_queued_question_answer queue then
    reconcile_recovered_answers host editor queue Prune_settled
  else []

let review_recovered_question_answers host editor queue =
  if queue.recovered_answers then
    reconcile_recovered_answers host editor queue Review_unresolved
  else []

(* Apply receipts before queue recovery.  Keep local drafts
   out of the editor until replay has processed both the
   history page and any buffered turn events.
   [confirmed] is the question_item_ids parsed from user
   messages in the replayed turns. *)
let prepare_question_replay host editor queue confirmed =
  (match editor with
   | Some editor ->
       editor.unanswered <-
         List.filter
           (fun id -> not (List.mem id confirmed))
           editor.unanswered
   | None -> ());
  let effects = prune_recovered_answers host editor queue in
  queue.recovered_answers <- has_queued_question_answer queue;
  let unanswered_count =
    match editor with Some q -> List.length q.unanswered | None -> 0
  in
  if unanswered_count = 0 then (None, effects)
  else
    let saved = capture_questions host editor in
    clear_question_notification host;
    (saved, effects @ [ Clear_pending_questions ])

(* text_formatting::truncate_text: overflow keeps
   max-3 graphemes + "..." (max >= 3), a bare prefix
   below 3; exactly-at-limit is unchanged.  The earlier
   bare-prefix form made a 30-grapheme question
   notification title 30 chars of title with no
   ellipsis where upstream shows 27 + "...". *)
let truncate_text = Codex_precision_table_text.truncate_text

(* Rust str::trim: Unicode White_Space both ends (the
   async-question title trim in chatwidget/questions.rs
   and the PowerShell stderr trim in app/history_ui.rs
   both use it); ASCII-only trimming kept NBSP and
   ideographic-space padding upstream removes. *)
let trim = Codex_markdown_table_render.trim_whitespace

let add_async_questions editor queue ~message_id questions
    ~push =
  let previous_count =
    match editor with
    | Some q -> List.length q.unanswered
    | None -> 0
  in
  push message_id questions;
  let added_count =
    (match editor with
     | Some q -> List.length q.unanswered
     | None -> 0)
    - previous_count
  in
  let notify_effects =
    if added_count > 0 then
      let title =
        match questions with
        | [ question ] when trim question.title <> "" ->
            truncate_text (trim question.title) 30
        | _ when added_count = 1 -> "Question requested"
        | _ -> Printf.sprintf "%d questions requested" added_count
      in
      [ Notify (Async_question title) ]
    else []
  in
  ignore queue;
  notify_effects @ [ Refresh_pending_input_preview ]

let should_queue_question_answer host queue =
  host.cloud_input_waiting || queue.submissions_paused
  || (host.plan_streaming_in_tui && not host.persistent_turn)
  || (queue.user_turn_pending_start && not host.agent_turn_running)
  || host.only_user_shell_commands_running

(* Replay can span both a history page and buffered events.
   Reconcile once their final turn is known, so an earlier
   start cannot erase a later saved draft. *)
let restore_replayed_questions host editor saved =
  match saved with
  | None -> []
  | Some saved ->
      let completed = ref None in
      (match (saved.async_turn_id, host.question_turn) with
       | Some turn, Some latest ->
           if
             turn <> latest.Codex_turn_lifecycle_state.q_id
             || latest.q_status = Failed
             || latest.q_status = Interrupted
           then saved.pending_ids <- []
           else if latest.q_status = Completed then
             completed := Some turn
       | _ -> ());
      let effects = ref [ Restore_questions (Some saved) ] in
      (match !completed with
       | Some turn ->
           effects :=
             !effects @ finish_async_questions host editor turn
       | None -> ());
      if not (can_show_question_editor host) then
        (match editor with
         | Some q -> q.expanded <- false
         | None -> ());
      !effects @ [ Refresh_pending_input_preview ]

(* [accept] performs the queue/submit and reports accepted;
   [composer_draft] snapshots before, [composer_changed]
   reports whether the failed attempt disturbed the draft. *)
let handle_question_key host editor queue key ~accept
    ~composer_changed ~pop_queued_composer =
  let has_pending =
    match editor with Some q -> q.unanswered <> [] | None -> false
  in
  if host.has_active_view || not has_pending then (false, [])
  else if key.kind = Release then
    ( (match editor with Some q -> q.expanded | None -> false),
      [] )
  else
    let expanded =
      match editor with Some q -> q.expanded | None -> false
    in
    let editing =
      expanded
      &&
      match editor with
      | Some q -> q.handles_key_as_editing key
      | None -> false
    in
    let forward = host.edit_queued_message_pressed key in
    let backward = host.prompt_stack_back_pressed key in
    if key.kind = Press && not editing && (forward || backward)
    then
      (* The answer binding doubles as queue recall.  A
         blocked question still owns the key; recalling here
         would overwrite the hidden draft. *)
      if forward && not (can_show_question_editor host) then
        (true, [])
      else
        let navigated =
          match editor with
          | Some q when q.expanded ->
              if q.navigate forward then Some [ Request_redraw ]
              else if backward then (
                q.expanded <- false;
                Some [ Request_redraw ])
              else None
          | _ -> None
        in
        match navigated with
        | Some effects -> (true, effects)
        | None ->
            if
              forward && host.no_modal_or_popup_active
              && not expanded
            then (
              (match editor with
               | Some q -> q.expanded <- true
               | None -> ());
              (true, [ Request_redraw ]))
            else if
              expanded && forward
              && not host.blocks_direct_input
              && not host.block_recovered_recall
              && pop_queued_composer ()
            then (
              (match editor with
               | Some q -> q.expanded <- false
               | None -> ());
              ( true,
                [ Pop_latest_queued_composer_state;
                  Restore_composer_state;
                  Refresh_pending_input_preview; Request_redraw ] ))
            else (expanded, [])
    else if not expanded then (false, [])
    else if
      host.skip_question_pressed key
      && (host.read_only_history
          || ((host.blocks_direct_input
               || host.has_misalignment_policy_violation)
              &&
              match editor with
              | Some q -> q.skip_would_submit ()
              | None -> false))
    then (true, [])
    else
      let effects = ref [] in
      (if key.code = Esc && host.question_esc_back && not editing
       then
         match editor with
         | Some q -> q.expanded <- false
         | None -> ()
       else if key.ctrl && key.code = Char 'c' then
         effects := [ On_ctrl_c ]
       else
         let interrupting =
           (not editing) && host.interrupt_turn_pressed key
         in
         effects := [ Bottom_pane_handle_key key ];
         if interrupting then
           effects := !effects @ [ Pause_active_goal_for_interrupt ];
         let submission =
           match editor with
           | Some q ->
               let s = q.editor_submission in
               q.editor_submission <- None;
               s
           | None -> None
         in
         match submission with
         | None -> ()
         | Some submission ->
             if host.blocks_direct_input then
               effects :=
                 !effects
                 @ [ Add_error_message parent_owned_input_message ]
             else if host.has_misalignment_policy_violation then ()
             else
               let queued =
                 submission.queued
                 || should_queue_question_answer host queue
               in
               let accepted = accept ~queued submission.text in
               effects :=
                 !effects
                 @ [ (if queued then
                        Queue_question_answer submission.text
                      else Submit_question_answer submission.text) ];
               if accepted then (
                 queue.recovered_answers <-
                   queue.recovered_answers
                   || host.thread_stream_disconnected;
                 match editor with
                 | Some q ->
                     q.unanswered <-
                       List.filter
                         (fun id ->
                           not
                             (List.mem id submission.question_ids))
                         q.unanswered
                 | None -> ())
               else if composer_changed () then
                 effects := !effects @ [ Restore_composer_state ]);
      (true, !effects @ [ Request_redraw ])
