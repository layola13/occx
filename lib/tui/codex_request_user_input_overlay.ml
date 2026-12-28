(* Request-user-input overlay queue/commit semantics
   (unit-test tui round four).
   Upstream: bottom_pane/request_user_input/mod.rs at
   52baeae.  codex_elicitation_surface carries the single
   question form; this module adds the overlay layer the
   unit tests pin: FIFO request queue, per-question
   committed flags (highlighted/skipped/draft answers are
   unanswered and submit empty, never the highlighted
   option), notes focus rules, resolved-request dismissal
   without emitting events, interrupt discarding the
   queue, and non-blocking auto-resolution (60s hidden
   grace + 60s visible countdown, expiry emits an empty
   answer map).  Fail-open guard: an uncommitted draft
   or highlighted option must never be submitted as an
   answer.
   ococ overlap registered only; no replacement. *)

module E = Codex_elicitation_surface

type request = {
  request_id : string;
  questions : E.question list;
  is_blocking : bool;
}

type answer_state = {
  mutable selected_idx : int option;
  mutable draft : string;
  mutable committed : bool;
  mutable notes_visible : bool;
}

type focus = Options | Notes

type event =
  | Answer of string * (string * string list) list
  | Interrupt

type overlay = {
  mutable request : request;
  mutable queue : request list;
  mutable answers : answer_state list;
  mutable index : int;
  mutable focus : focus;
  mutable done_ : bool;
  mutable events : event list;
  mutable started_at_ms : int;
}

let auto_resolution_hidden_grace_ms = 60_000
let auto_resolution_visible_countdown_ms = 60_000

let has_options question = question.E.question_options <> []

let option_rows question =
  if has_options question && question.E.question_is_other then
    question.E.question_options
    @ [ { E.option_label = E.none_label;
          option_description = E.none_description } ]
  else question.E.question_options

let fresh_answers request =
  List.map
    (fun question ->
      { selected_idx = (if has_options question then Some 0 else None);
        draft = "";
        committed = false;
        notes_visible = false })
    request.questions

let focus_for request index =
  match List.nth_opt request.questions index with
  | Some question when has_options question -> Options
  | _ -> Notes

let create ?(started_at_ms = 0) request =
  { request;
    queue = [];
    answers = fresh_answers request;
    index = 0;
    focus = focus_for request 0;
    done_ = false;
    events = [];
    started_at_ms }

let is_complete overlay = overlay.done_
let current_index overlay = overlay.index
let current_question overlay =
  List.nth_opt overlay.request.questions overlay.index
let current_answer overlay = List.nth_opt overlay.answers overlay.index

let notes_ui_visible overlay =
  match (current_question overlay, current_answer overlay) with
  | Some question, Some answer ->
      has_options question && answer.notes_visible
  | _ -> false

let answer_values question answer =
  if not answer.committed then []
  else if has_options question then
    match answer.selected_idx with
    | None -> []
    | Some idx -> (
        match List.nth_opt (option_rows question) idx with
        | None -> []
        | Some row ->
            if String.trim answer.draft = "" then [ row.E.option_label ]
            else
              [ row.E.option_label;
                "user_note: " ^ String.trim answer.draft ])
  else if String.trim answer.draft = "" then []
  else [ answer.draft ]

let unanswered_count overlay =
  List.fold_left2
    (fun acc question answer ->
      if answer_values question answer = [] then acc + 1 else acc)
    0 overlay.request.questions overlay.answers

let advance_queue_or_complete overlay =
  match overlay.queue with
  | next :: rest ->
      overlay.request <- next;
      overlay.queue <- rest;
      overlay.answers <- fresh_answers next;
      overlay.index <- 0;
      overlay.focus <- focus_for next 0
  | [] -> overlay.done_ <- true

let submit_answers overlay =
  let answers =
    List.map2
      (fun question answer ->
        (question.E.question_id, answer_values question answer))
      overlay.request.questions overlay.answers
  in
  overlay.events <-
    overlay.events @ [ Answer (overlay.request.request_id, answers) ];
  advance_queue_or_complete overlay

let try_consume overlay request =
  overlay.queue <- overlay.queue @ [ request ]

(* Resolved elsewhere: drop current (advance) or queued
   (remove only that prompt); never emit answer/interrupt. *)
let dismiss_resolved overlay request_id =
  let before = List.length overlay.queue in
  overlay.queue <-
    List.filter (fun q -> q.request_id <> request_id) overlay.queue;
  if overlay.request.request_id = request_id then begin
    advance_queue_or_complete overlay;
    true
  end
  else List.length overlay.queue <> before

let interrupt overlay =
  overlay.queue <- [];
  overlay.events <- overlay.events @ [ Interrupt ];
  overlay.done_ <- true

let move_question overlay next =
  let total = List.length overlay.request.questions in
  if total = 0 then ()
  else begin
    (* leaving a freeform question with an edited draft
       resets its commit: the draft is not an answer
       until Enter commits it again *)
    (match (current_question overlay, current_answer overlay) with
     | Some question, Some answer when not (has_options question) ->
         if answer.committed && answer.draft = "" then
           answer.committed <- false
     | _ -> ());
    overlay.index <-
      if next then (overlay.index + 1) mod total
      else (overlay.index - 1 + total) mod total;
    overlay.focus <-
      (match (current_question overlay, current_answer overlay) with
       | Some question, Some answer
         when has_options question && answer.notes_visible ->
           Notes
       | _ -> focus_for overlay.request overlay.index)
  end

let set_draft overlay text =
  match current_answer overlay with
  | Some answer ->
      if answer.draft <> text then begin
        answer.draft <- text;
        (* editing a committed freeform draft un-commits *)
        (match current_question overlay with
         | Some question when not (has_options question) ->
             answer.committed <- false
         | _ -> ())
      end
  | None -> ()

let composer_text overlay =
  match current_answer overlay with
  | Some answer -> answer.draft
  | None -> ""

type auto_timing =
  | Disabled
  | Hidden_grace of int
  | Visible_countdown of int
  | Due

let auto_resolution_timing_at overlay now_ms =
  if overlay.request.is_blocking then Disabled
  else
    let elapsed = max 0 (now_ms - overlay.started_at_ms) in
    if elapsed < auto_resolution_hidden_grace_ms then
      Hidden_grace (auto_resolution_hidden_grace_ms - elapsed)
    else
      let visible = elapsed - auto_resolution_hidden_grace_ms in
      if visible < auto_resolution_visible_countdown_ms then
        Visible_countdown
          (auto_resolution_visible_countdown_ms - visible)
      else Due

let auto_resolution_next_frame_delay_at overlay now_ms =
  match auto_resolution_timing_at overlay now_ms with
  | Disabled -> None
  | Hidden_grace remaining | Visible_countdown remaining ->
      Some (min remaining 1000)
  | Due -> Some 0

let auto_resolution_countdown_text_at overlay now_ms =
  match auto_resolution_timing_at overlay now_ms with
  | Visible_countdown remaining ->
      let seconds = (remaining + 999) / 1000 in
      Some (Printf.sprintf "%d:%02d" (seconds / 60) (seconds mod 60))
  | _ -> None

(* Expiry emits an empty answer map (no answers at all,
   not even empty per-question lists) and completes. *)
let pre_draw_tick_at overlay now_ms =
  match auto_resolution_timing_at overlay now_ms with
  | Due when not overlay.done_ ->
      overlay.events <-
        overlay.events @ [ Answer (overlay.request.request_id, []) ];
      advance_queue_or_complete overlay;
      true
  | _ -> false

type key =
  | Enter
  | Esc
  | Tab
  | Backspace
  | Up
  | Down
  | Left
  | Right
  | Char_key of char

let clear_notes overlay =
  match current_answer overlay with
  | Some answer ->
      answer.draft <- "";
      answer.notes_visible <- false;
      answer.committed <- false;
      overlay.focus <- Options
  | None -> ()

let commit_current_and_advance overlay =
  (match current_answer overlay with
   | Some answer -> answer.committed <- true
   | None -> ());
  if overlay.index + 1 >= List.length overlay.request.questions then
    submit_answers overlay
  else move_question overlay true

let handle_key overlay key =
  if overlay.done_ then ()
  else
    match (current_question overlay, current_answer overlay) with
    | None, _ | _, None -> ()
    | Some question, Some answer -> (
        let options = has_options question in
        match key with
        | Esc ->
            if options && answer.notes_visible then clear_notes overlay
            else interrupt overlay
        | Tab ->
            if not options then ()
            else if answer.notes_visible then clear_notes overlay
            else begin
              answer.notes_visible <- true;
              overlay.focus <- Notes
            end
        | Enter ->
            if options then begin
              if answer.selected_idx <> None then
                commit_current_and_advance overlay
            end
            else if String.trim answer.draft = "" then begin
              (* empty freeform Enter: unanswered, advance
                 without committing *)
              answer.committed <- false;
              if
                overlay.index + 1
                >= List.length overlay.request.questions
              then submit_answers overlay
              else move_question overlay true
            end
            else commit_current_and_advance overlay
        | Backspace ->
            if answer.notes_visible && answer.draft = "" then begin
              answer.notes_visible <- false;
              overlay.focus <- Options
            end
            else if overlay.focus = Notes || not options then begin
              let n = String.length answer.draft in
              if n > 0 then begin
                answer.draft <- String.sub answer.draft 0 (n - 1);
                if not options then answer.committed <- false
              end
            end
            else begin
              answer.selected_idx <- None;
              answer.committed <- false;
              answer.notes_visible <- false
            end
        | Down | Char_key 'j'
          when options && overlay.focus = Options ->
            let len = List.length (option_rows question) in
            if len > 0 then
              answer.selected_idx <-
                Some
                  (match answer.selected_idx with
                   | None -> 0
                   | Some i -> (i + 1) mod len)
        | Up | Char_key 'k' when options && overlay.focus = Options ->
            let len = List.length (option_rows question) in
            if len > 0 then
              answer.selected_idx <-
                Some
                  (match answer.selected_idx with
                   | None -> len - 1
                   | Some i -> (i - 1 + len) mod len)
        | Right | Char_key 'l'
          when options && overlay.focus = Options ->
            move_question overlay true
        | Left | Char_key 'h'
          when options && overlay.focus = Options ->
            move_question overlay false
        | Char_key c ->
            if overlay.focus = Notes || not options then
              set_draft overlay (answer.draft ^ String.make 1 c)
            else if c >= '1' && c <= '9' then begin
              let idx = Char.code c - Char.code '1' in
              if idx < List.length (option_rows question) then begin
                answer.selected_idx <- Some idx;
                commit_current_and_advance overlay
              end
            end
            (* typing in options does not open notes *)
        | Up | Down | Left | Right -> ())
