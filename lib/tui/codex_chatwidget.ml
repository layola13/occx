(* ChatWidget core state + turn lifecycle transitions.
   Upstream: codex-rs/tui/src/chatwidget.rs (ChatWidget
   fields: bottom_pane, transcript, current_collaboration_mode
   + active mask, turn_lifecycle, input_queue, interrupts,
   reasoning_buffer, status_state, thread_id/name,
   active_side_conversation, raw_output_mode, placeholders)
   + chatwidget/{input_flow,input_queue,interrupts,
   turn_lifecycle,streaming,slash_dispatch}.rs.
   First pass: the OCCX-020 minimal closed loop — submit /
   queue / interrupt / streaming cells / approval overlay /
   ctrl-c & esc semantics, popup/history-search Esc
   routing, backtrack.
   ococ reuse: lib/mini_live.ml + mini_service.ml session
   loop shapes; lib/tui_event_loop.ml footer/status.
   Pickers: Codex_picker/Codex_theme/Codex_onboarding_resume_pager;
   slash dispatch: Codex_slash_dispatch (second pass).
   Remaining: plan mode mask details, multi-agent,
   voice, pets, realtime — chatwidget/*.rs. *)

type collaboration_mode = Default | Plan

type turn_state =
  | Idle
  | Running (* task in progress, streaming *)
  | Interrupting (* interrupt requested, awaiting turn end *)

type queued_message = {
  text : string;
  action : Codex_composer.queued_action;
}

type t = {
  composer : Codex_composer.t;
  transcript : Codex_history_cell.transcript;
  turn : turn_state;
  input_queue : queued_message list;
  collaboration_mode : collaboration_mode;
  raw_output_mode : bool;
  collapse_turn_details : bool;
    (* config tui.collapse_turn_details, default true:
       adjacent tool calls fold into one summary row in
       the main transcript (turn_details.rs) *)
  active_side_conversation : bool;
  thread_id : string option;
  thread_name : string option;
  model : string option;
  reasoning_buffer : string;
  approval : Codex_approval.t;
  footer_mode : Codex_status.footer_mode;
  (* double-press quit arming (ctrl-c/ctrl-d): first press
     clears draft / shows reminder, second quits *)
  quit_armed : bool;
  esc_armed : bool;
  status_line_items : string list;
  (* Live-wired decision state (close round E): the
     status-surface override, status turn lifecycle,
     tool-activity rows and streaming fence holdback
     modules are delegated to from the real dispatch /
     paint paths below, not only pinned in checks. *)
  status_surface : Codex_chatwidget_status_surface_state.surface;
  status_turn : Codex_chatwidget_status_surface_state.turn;
  activity_rows :
    Codex_chatwidget_activity_rendering_aux_state.row list;
  streaming_fence : (char * int * string) option;
}

let create () =
  {
    composer = Codex_composer.create ();
    transcript = Codex_history_cell.empty_transcript;
    turn = Idle;
    input_queue = [];
    collaboration_mode = Default;
    raw_output_mode = false;
    collapse_turn_details = true;
    active_side_conversation = false;
    thread_id = None;
    thread_name = None;
    model = None;
    reasoning_buffer = "";
    approval = Codex_approval.empty;
    footer_mode = Codex_status.Composer_empty;
    quit_armed = false;
    esc_armed = false;
    status_line_items = Codex_status_items.default_ids;
    status_surface =
      Codex_chatwidget_status_surface_state.empty_surface;
    status_turn = Codex_chatwidget_status_surface_state.turn_idle;
    activity_rows = [];
    streaming_fence = None;
  }

(* Effects the app layer must perform (Op/AppEvent upstream). *)
type effect =
  | Start_turn of string
  | Queue_message of queued_message
  | Interrupt_turn
  | Dispatch_slash of Codex_slash.command * string
  | Unrecognized_command of string
  | Run_shell of string
  | Quit
  | Approval_decided of Codex_approval.request * Codex_approval.decision
  | Redraw

(* Turn lifecycle delegation: starting a turn arms the
   status-surface turn state and drops finished activity
   rows from the previous turn (pending rows are kept:
   they belong to a still-live call); finishing a turn
   disarms it, interrupts any still-pending activity row
   (finalize semantics: queued completions have already
   landed via on_activity_completed, the remainder never
   returned) and clears the streaming fence. *)
let begin_turn t =
  {
    t with
    turn = Running;
    status_turn =
      Codex_chatwidget_status_surface_state.turn_start t.status_turn;
    activity_rows =
      List.filter
        (fun r ->
          r.Codex_chatwidget_activity_rendering_aux_state.pending)
        t.activity_rows;
  }

let finish_turn t =
  {
    t with
    status_turn =
      Codex_chatwidget_status_surface_state.turn_finish t.status_turn;
    activity_rows =
      Codex_chatwidget_activity_rendering_aux_state.interrupt_rows
        t.activity_rows;
    streaming_fence = None;
  }

(* Inline /title and /statusline arguments are applied
   session-only through the status-surface decision
   module; an ambiguous/conflicting command changes
   nothing and surfaces its error as a notice cell
   (fail-closed, never a silent picker fallback).  The
   bare command still dispatches to the setup picker. *)
let apply_status_surface_command t kind args =
  let surface, result =
    Codex_chatwidget_status_surface_state.apply_inline
      ~ambiguous_monthly:false t.status_surface kind args
  in
  match result with
  | Ok _ ->
      let status_line_items =
        match surface.status_line with
        | Some items -> items
        | None -> t.status_line_items
      in
      ({ t with status_surface = surface; status_line_items },
       [ Redraw ])
  | Error message ->
      ( {
          t with
          transcript =
            Codex_history_cell.commit t.transcript
              (Codex_history_cell.Notice { text = message });
        },
        [ Redraw ] )

let status_surface_kind (c : Codex_slash.command) =
  match c.variant with
  | "Title" -> Some `Title
  | "Statusline" -> Some `Statusline
  | _ -> None

(* Tool-activity rows: progress/completion touch only the
   owning call id (and owning turn for recovery); unknown
   or finished ids change nothing.  Pending rows are
   painted above the composer by Codex_render. *)
let on_activity_started t ~id ~turn ~label =
  {
    t with
    activity_rows =
      t.activity_rows
      @ [
          Codex_chatwidget_activity_rendering_aux_state.mk_row ~id
            ~turn ~label;
        ];
  }

let on_activity_progress t ~id ~message =
  {
    t with
    activity_rows =
      Codex_chatwidget_activity_rendering_aux_state.apply_progress
        t.activity_rows ~id ~message;
  }

let on_activity_completed t ~id ~result =
  {
    t with
    activity_rows =
      Codex_chatwidget_activity_rendering_aux_state.complete_row
        t.activity_rows ~id ~result;
  }

let on_activity_recovered t ~id ~turn ~result =
  {
    t with
    activity_rows =
      Codex_chatwidget_activity_rendering_aux_state.recover_row
        t.activity_rows ~id ~turn ~result;
  }

let pending_activity_ids t =
  Codex_chatwidget_activity_rendering_aux_state.pending_ids
    t.activity_rows

(* One painted line per pending row: label plus its
   latest progress, truncated to the pane width with an
   ellipsis (never overflowing). *)
let pending_activity_lines t ~width =
  t.activity_rows
  |> List.filter
       (fun r ->
         r.Codex_chatwidget_activity_rendering_aux_state.pending)
  |> List.map (fun r ->
         let open Codex_chatwidget_activity_rendering_aux_state in
         let text =
           if r.progress = "" then r.label
           else r.label ^ ": " ^ r.progress
         in
         "  "
         ^ truncate_status ~limit:(max 4 (width - 2)) text)

(* Streaming repaint cadence: ticks are due only while a
   turn is running (a stopped stream never repaints) and
   the interval has elapsed. *)
let stream_repaint_due t ~elapsed ~interval =
  Codex_chatwidget_status_usage_model_activity_state
  .stream_tick_due
    ~stopped:(not (t.turn = Running))
    ~elapsed ~interval

let is_task_running t = t.turn = Running

let sync_composer t =
  {
    t with
    composer =
      {
        t.composer with
        is_task_running = is_task_running t;
        queue_submissions = is_task_running t;
      };
  }

(* Empty user shell command ("!" alone or only Unicode
   whitespace after it): upstream submit_shell_command
   (chatwidget/input_submission.rs line 63) trims with
   Rust str::trim (Unicode White_Space) and, when empty,
   inserts the USER_SHELL_COMMAND_HELP info cell
   (chatwidget.rs lines 490-491; new_info_event joins
   title and hint with one space) and continues with no
   shell op and no model turn. *)
let commit_shell_help t =
  {
    t with
    transcript =
      Codex_history_cell.commit t.transcript
        (Codex_history_cell.Notice
           {
             text =
               "Prefix a command with ! to run it locally \
                Example: !ls";
           });
  }

(* Submit path: idle -> start turn + user cell; running ->
   queue (Tab semantics / during-task Queue commands);
   slash dispatch honours during_task: Disable commands are
   rejected while running, Queue commands enqueue. *)
let handle_input_result t result =
  match result with
  | Codex_composer.None_ | Codex_composer.Parent_owned_input_blocked ->
      (t, [])
  | Codex_composer.Side_unavailable message ->
      (* side slash gate: upstream error cell, no op, the
         draft stays in the composer *)
      ( { t with
          transcript =
            Codex_history_cell.commit t.transcript
              (Codex_history_cell.Notice { text = message }) },
        [ Redraw ] )
  | Codex_composer.Submitted text ->
      if
        t.composer.config.shell_commands_enabled
        && (not t.active_side_conversation)
        && String.length text > 0 && text.[0] = '!'
        (* composer shell mode: "!cmd" is a user shell
           command (Run_shell), not a model prompt; the
           exec cell is committed by the loop with output.
           With shell commands disabled the same text is a
           plain model prompt.  The command trim is Rust
           str::trim (Unicode White_Space), not OCaml
           String.trim (ASCII only). *)
      then
        let cmd =
          Codex_markdown_table_render.trim_whitespace
            (String.sub text 1 (String.length text - 1))
        in
        if is_task_running t then
          let q = { text = cmd; action = Codex_composer.Run_shell } in
          ( { t with input_queue = t.input_queue @ [ q ] },
            [ Queue_message q ] )
        else if cmd = "" then (commit_shell_help t, [ Redraw ])
        else (t, [ Run_shell cmd ])
      else if is_task_running t then
        let q = { text; action = Codex_composer.Plain } in
        ({ t with input_queue = t.input_queue @ [ q ] }, [ Queue_message q ])
      else
        ( begin_turn
            {
              t with
              transcript =
                Codex_history_cell.commit t.transcript
                  (Codex_history_cell.User
                     { message = text; image_count = 0 });
            }
          |> sync_composer,
          [ Start_turn text ] )
  | Codex_composer.Unknown_command name ->
      (t, [ Unrecognized_command name ])
  | Codex_composer.Queued (text, action) ->
      let q = { text; action } in
      ({ t with input_queue = t.input_queue @ [ q ] }, [ Queue_message q ])
  | Codex_composer.Command c -> (
      match (is_task_running t, c.Codex_slash.during_task) with
      | true, Codex_slash.Disable -> (t, [ Redraw ])
      | true, Codex_slash.Queue ->
          let q =
            { text = "/" ^ c.command; action = Codex_composer.Parse_slash }
          in
          ({ t with input_queue = t.input_queue @ [ q ] },
           [ Queue_message q ])
      | _ -> (t, [ Dispatch_slash (c, "") ]))
  | Codex_composer.Command_with_args (c, args) -> (
      match status_surface_kind c with
      | Some kind when args <> "" ->
          apply_status_surface_command t kind args
      | _ -> (
          match (is_task_running t, c.Codex_slash.during_task) with
          | true, Codex_slash.Disable -> (t, [ Redraw ])
          | true, Codex_slash.Queue ->
              let q =
                {
                  text = "/" ^ c.command ^ " " ^ args;
                  action = Codex_composer.Parse_slash;
                }
              in
              ({ t with input_queue = t.input_queue @ [ q ] },
               [ Queue_message q ])
          | _ -> (t, [ Dispatch_slash (c, args) ])))

(* Turn completion: finalize streaming cell, drain one queued
   message into the next turn. *)
let on_turn_complete t =
  let t =
    finish_turn
      {
        t with
        turn = Idle;
        transcript = Codex_history_cell.finalize_stream t.transcript;
        reasoning_buffer = "";
      }
  in
  let rec drain t =
    match t.input_queue with
    | [] -> (sync_composer t, [])
    | q :: rest -> (
        let t = { t with input_queue = rest } in
        match q.action with
        | Codex_composer.Run_shell when t.active_side_conversation ->
            (* queued before entering side (or by a path
               that bypassed the composer gate): a side
               thread never runs shell commands, the bang
               text submits literally *)
            ( { t with
                turn = Running;
                transcript =
                  Codex_history_cell.commit t.transcript
                    (Codex_history_cell.User
                       { message = "!" ^ q.text; image_count = 0 }) }
              |> sync_composer,
              [ Start_turn ("!" ^ q.text) ] )
        | Codex_composer.Run_shell ->
            let cmd =
              Codex_markdown_table_render.trim_whitespace q.text
            in
            if cmd = "" then
              (* queued empty bang: help cell on dequeue,
                 then drain the next queued input
                 (QueueDrain::Continue upstream) *)
              drain (commit_shell_help t)
            else
              (* queued shell command runs as shell, never
                 as a model turn *)
              (sync_composer t, [ Run_shell cmd ])
        | Codex_composer.Parse_slash -> (
            match Codex_slash.parse_input q.text with
            | Codex_slash.Bare c
              when t.active_side_conversation
                   && (c.command = "rename"
                       || not c.available_in_side_conversation) ->
                drain
                  { t with
                    transcript =
                      Codex_history_cell.commit t.transcript
                        (Codex_history_cell.Notice
                           { text =
                               Codex_chatwidget_composer_side_state
                               .side_unavailable c.command }) }
            | Codex_slash.With_args (c, _)
              when t.active_side_conversation
                   && (c.command = "rename"
                       || not c.available_in_side_conversation) ->
                drain
                  { t with
                    transcript =
                      Codex_history_cell.commit t.transcript
                        (Codex_history_cell.Notice
                           { text =
                               Codex_chatwidget_composer_side_state
                               .side_unavailable c.command }) }
            | Codex_slash.Bare c ->
                (sync_composer t, [ Dispatch_slash (c, "") ])
            | Codex_slash.With_args (c, args) -> (
                match status_surface_kind c with
                | Some kind ->
                    let t, effects =
                      apply_status_surface_command t kind args
                    in
                    (sync_composer t, effects)
                | None ->
                    (sync_composer t, [ Dispatch_slash (c, args) ]))
            | Codex_slash.Unknown _ | Codex_slash.Not_a_command ->
                (sync_composer t, [ Redraw ]))
        | Codex_composer.Plain | Codex_composer.Literal
        | Codex_composer.Persistent_command ->
            ( begin_turn
                {
                  t with
                  transcript =
                    Codex_history_cell.commit t.transcript
                      (Codex_history_cell.User
                         { message = q.text; image_count = 0 });
                }
              |> sync_composer,
              [ Start_turn q.text ] ))
  in
  drain t

(* Streaming fence holdback tracking: each delta
   re-evaluates the tail; an unclosed fence with an info
   string is held in streaming_fence, a possible closing
   line releases it, and turn finish clears it.  The
   tail text itself is preserved verbatim either way. *)
let on_agent_delta t delta =
  let transcript = Codex_history_cell.stream_delta t.transcript delta in
  let streaming_fence =
    match transcript.streaming with
    | Some (Codex_history_cell.Agent_streaming_tail { text }) -> (
        match t.streaming_fence with
        | Some (marker, marker_len, _)
          when List.exists
                 (fun line ->
                   Codex_chatwidget_dot_ide_streaming_state
                   .possible_closing_line line ~marker ~marker_len)
                 (String.split_on_char '\n' delta) ->
            None
        | _ ->
            Codex_chatwidget_dot_ide_streaming_state.fence_detect
              text)
    | _ -> None
  in
  { t with transcript; streaming_fence }

let on_reasoning_delta t delta =
  { t with reasoning_buffer = t.reasoning_buffer ^ delta }

(* Interrupt (Esc while running, chat.interrupt_turn):
   Running -> Interrupting; completion then lands in
   on_turn_interrupted which commits the notice cell. *)
let request_interrupt t =
  match t.turn with
  | Running -> ({ t with turn = Interrupting }, [ Interrupt_turn ])
  | Idle | Interrupting -> (t, [])

let on_turn_interrupted t =
  let t =
    finish_turn
      {
        t with
        turn = Idle;
        transcript =
          Codex_history_cell.commit
            (Codex_history_cell.discard_stream t.transcript)
            (Codex_history_cell.Interruption_notice None);
        reasoning_buffer = "";
      }
  in
  (sync_composer t, [])

(* Ctrl+C: approval overlay first (bottom pane routing),
   then clear non-empty draft, then arm quit; second press
   quits. While running, first press interrupts upstream
   in some paths — first pass: interrupt takes precedence
   over quit-arming. *)
let handle_ctrl_c t =
  if Codex_approval.is_active t.approval then (t, [])
  else if is_task_running t then request_interrupt t
  else if not (Codex_composer.is_empty t.composer) then
    let composer, _ = Codex_composer.clear_for_ctrl_c t.composer in
    ({ t with composer; quit_armed = false }, [ Redraw ])
  else
    (* oracle PTY: one Ctrl-C on an empty composer quits
       (Session ID line); arming is for Ctrl-D / draft
       paths, not this one *)
    (t, [ Quit ])

(* Backtrack (app_backtrack.rs): restore the last user
   message into the composer for editing and drop it (and
   everything after it) from the transcript. *)
let backtrack t =
  (* find the LAST user cell *)
  let cells = t.transcript.committed in
  let rec last_user idx best = function
    | [] -> best
    | Codex_history_cell.User { message; _ } :: rest ->
        last_user (idx + 1) (Some (idx, message)) rest
    | _ :: rest -> last_user (idx + 1) best rest
  in
  match last_user 0 None cells with
  | None -> (t, [ Redraw ])
  | Some (idx, message) ->
      let kept =
        List.filteri (fun i _ -> i < idx) cells
      in
      ( { t with
          transcript = { committed = kept; streaming = None };
          composer =
            { t.composer with
              editor =
                Codex_textarea.set_text t.composer.editor message;
              popup = None };
          esc_armed = false;
          footer_mode = Codex_status.Composer_has_draft },
        [ Redraw ] )

(* Esc: popup/history-search first, interrupt while
   running; idle first press arms backtrack hint, second
   backtracks to edit the previous message. *)
let handle_esc t =
  if t.footer_mode = Codex_status.Shortcut_overlay then
    (* Esc closes the shortcut overlay only; it does not
       arm the backtrack hint (oracle help-esc frame) *)
    ( { t with
        footer_mode =
          (if Codex_composer.is_empty t.composer then
             Codex_status.Composer_empty
           else Codex_status.Composer_has_draft) },
      [ Redraw ] )
  else if Codex_composer.popup_active t.composer then
    let composer, _ =
      Codex_composer.handle_key t.composer (Codex_key.plain Codex_key.Esc)
    in
    ({ t with composer }, [ Redraw ])
  else if is_task_running t then request_interrupt t
  else if not (Codex_composer.is_empty t.composer) then
    (* backtrack hint arms only on an empty composer
       (oracle main12 esc frame: draft present, esc
       leaves the warning footer) *)
    (t, [ Redraw ])
  else if t.esc_armed then backtrack t
  else if
    not
      (List.exists
         (function Codex_history_cell.User _ -> true | _ -> false)
         t.transcript.committed)
  then
    (* no previous message to edit: esc does not arm
       (alpha oracle blossom esc frame, fresh session) *)
    (t, [ Redraw ])
  else
    ( { t with esc_armed = true; footer_mode = Codex_status.Esc_hint },
      [ Redraw ] )

let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  if Codex_approval.is_active t.approval then
    match Codex_approval.handle_key t.approval ev with
    | Codex_approval.Decided (req, decision, approval) ->
        ({ t with approval }, [ Approval_decided (req, decision) ])
    | Codex_approval.Moved approval -> ({ t with approval }, [ Redraw ])
    | Codex_approval.Ignored approval -> ({ t with approval }, [])
  else if ev = with_ctrl (Char 'c') || ev = with_ctrl (Char 'd') then
    handle_ctrl_c t
  else if action_pressed "chat" "interrupt_turn" ev then handle_esc t
  else if ev.code = Back_tab then
    (* shift-tab cycles collaboration mode *)
    let collaboration_mode =
      match t.collaboration_mode with Default -> Plan | Plan -> Default
    in
    ({ t with collaboration_mode }, [ Redraw ])
  else if action_pressed "composer" "toggle_shortcuts" ev
          && Codex_composer.is_empty t.composer
  then
    ( {
        t with
        footer_mode =
          Codex_status.toggle_shortcut_mode t.footer_mode
            ~ctrl_c_hint:t.quit_armed ~is_empty:true;
      },
      [ Redraw ] )
  else
    let composer, result = Codex_composer.handle_key t.composer ev in
    (* Footer mode follows the draft (footer.rs): typing
       leaves Composer_empty (the "? for shortcuts" hint
       line clears), clearing restores it. Overlay/reminder
       modes are sticky until their own toggle. Any other
       key also disarms the double-Esc backtrack hint. *)
    let footer_mode =
      match t.footer_mode with
      | Codex_status.Composer_empty | Codex_status.Composer_has_draft ->
          if Codex_composer.is_empty composer then
            Codex_status.Composer_empty
          else Codex_status.Composer_has_draft
      | mode -> mode
    in
    handle_input_result
      { t with composer; quit_armed = false; esc_armed = false; footer_mode }
      result
