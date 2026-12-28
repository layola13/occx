(* Blocking prompt sub-loops (approval overlay +
   elicitation form) split out of
   codex_interactive_session for the line cap; the
   turn worker blocks on these while the main thread
   paints. ococ copy-style reuse: permission.ml
   hybrid gate interaction. *)

open Codex_session_state


(* Delayed prompt surfacing (close round C bucket 1,
   bottom_pane shell/status state): while the user is
   still typing (editor activity inside the 1s idle
   delay) an approval/question prompt must not surface,
   or the next draft keystroke would decide it
   (fail-open).  Keys during the delay stay composer
   text / queued draft exactly as in poll_input;
   esc/ctrl-c interrupts and the prompt never surfaces.
   Returns true when interrupted during the delay. *)
let set_draft_text session text =
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          composer =
            Codex_composer.sync_popup
              { chat.composer with
                editor = Codex_textarea.of_text text } } }

let wait_prompt_idle session =
  let rec loop () =
    match prompt_placement session with
    | Codex_bottom_pane_shell_status_state.Show_now -> false
    | Codex_bottom_pane_shell_status_state.Delayed -> (
        paint session;
        match
          Codex_terminal.read_event_timeout session.reader
            ~timeout_ms:50
        with
        | None -> loop ()
        | Some Codex_terminal.Resize ->
            refresh_size session;
            loop ()
        | Some (Codex_terminal.Key ev) ->
            let open Codex_key in
            if ev = plain Esc || ev = with_ctrl (Char 'c') then (
              session.interrupt_requested <- true;
              true)
            else (
              record_composer_activity session;
              (if ev.code = Tab || ev.code = Enter then
                 let draft =
                   String.trim
                     (Codex_composer.text
                        session.app.chat.composer)
                 in
                 if draft <> "" then (
                   session.queued_messages <-
                     session.queued_messages @ [ draft ];
                   set_draft_text session "")
               else if ev.code = Backspace then
                 let draft =
                   Codex_composer.text session.app.chat.composer
                 in
                 if draft <> "" then
                   set_draft_text session
                     (String.sub draft 0
                        (String.length draft - 1))
               else
                 match ev.code with
                 | Char c
                   when ev.modifiers = no_mods
                        || ev.modifiers = shift ->
                     set_draft_text session
                       (Codex_composer.text
                          session.app.chat.composer
                       ^ String.make 1 c)
                 | Text t when ev.modifiers = no_mods ->
                     set_draft_text session
                       (Codex_composer.text
                          session.app.chat.composer
                       ^ t)
                 | _ -> ());
              loop ())
        | Some _ -> loop ())
  in
  loop ()

let cancel_decision_for req =
  match req with
  | Codex_approval.Exec _ -> Codex_approval.Command Codex_approval.Cancel
  | Codex_approval.Apply_patch _ ->
      Codex_approval.File_change Codex_approval.Cancel
  | Codex_approval.Permissions_req _ ->
      Codex_approval.Permissions Codex_approval.Deny_permissions
  | Codex_approval.Mcp_elicitation_req _ ->
      Codex_approval.Mcp_elicitation `Cancel

(* Approval sub-loop; program status blocked:permission
   while waiting (entry 14). *)
let request_approval session req =
  if wait_prompt_idle session then cancel_decision_for req
  else (
  session.approval_active <- true;
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          approval = Codex_approval.enqueue chat.approval req } };
  set_program_status session
    (Codex_terminal_title_status.Blocked
       Codex_terminal_title_status.Permission);
  set_title session true;
  notify_user session "Approval requested";
  let rec loop () =
    paint session;
    match
      Codex_terminal.read_event_timeout session.reader ~timeout_ms:250
    with
    | None -> loop ()
    | Some Codex_terminal.Resize ->
        refresh_size session;
        loop ()
    | Some (Codex_terminal.Key ev) -> (
        let chat = session.app.chat in
        match Codex_approval.handle_key chat.approval ev with
        | Codex_approval.Decided (_req, decision, approval) ->
            session.app <-
              { session.app with chat = { chat with approval } };
            decision
        | Codex_approval.Moved approval ->
            session.app <-
              { session.app with chat = { chat with approval } };
            loop ()
        | Codex_approval.Ignored _ -> loop ())
    | Some _ -> loop ()
  in
  let decision = loop () in
  session.approval_active <- false;
  (* Cancel is upstream ReviewDecision::Abort: the turn
     is interrupted, not merely declined.  Decline (d)
     leaves the turn running. *)
  (match decision with
   | Codex_approval.Command Codex_approval.Cancel
   | Codex_approval.File_change Codex_approval.Cancel
   | Codex_approval.Mcp_elicitation `Cancel ->
       session.interrupt_requested <- true
   | _ -> ());
  set_program_status session Codex_terminal_title_status.Working;
  set_title session true;
  paint session;
  decision)

(* Elicitation sub-loop (entry 7): bottom-pane question
   form replacing the composer while the turn worker
   blocks; esc interrupts the turn. *)
let request_user_input session request =
  if wait_prompt_idle session then None
  else (
  session.elicitation_active <- true;
  set_program_status session
    (Codex_terminal_title_status.Blocked
       Codex_terminal_title_status.Permission);
  let state = ref (Codex_elicitation_surface.create request) in
  let rec loop () =
    let lines =
      Codex_elicitation_surface.lines ~width:session.width !state
    in
    let screen =
      Codex_render.screen_of_app ~width:session.width
        ~height:session.height
        ~version:session.options.version
        ~cwd_display:session.options.cwd_display
        ~model_label:session.options.model_label
        ~bottom_override:lines ~hide_warnings:true
        ?warning_label:(warning_label session) session.app
    in
    paint_screen session screen;
    match
      Codex_terminal.read_event_timeout session.reader ~timeout_ms:250
    with
    | None -> loop ()
    | Some Codex_terminal.Resize ->
        refresh_size session;
        loop ()
    | Some (Codex_terminal.Key ev) -> (
        match Codex_elicitation_surface.handle_key !state ev with
        | Codex_elicitation_surface.Continue next ->
            state := next;
            loop ()
        | Codex_elicitation_surface.Submit answers -> Some answers
        | Codex_elicitation_surface.Cancel ->
            session.interrupt_requested <- true;
            None)
    | Some _ -> loop ()
  in
  let answers = loop () in
  session.elicitation_active <- false;
  (match answers with
   | Some answers ->
       commit_cell session
         (Codex_history_cell.Session_info
            { text =
                Codex_elicitation_surface.answered_cell_text
                  request answers })
   | None -> ());
  set_program_status session Codex_terminal_title_status.Working;
  paint session;
  answers)

(* MCP elicitation supply (entry 7): same form, esc is a
   cancel outcome rather than a turn interrupt. *)
let request_elicitation session req =
  notify_user session
    ("Input requested by " ^ req.Codex_elicitation_surface.elicitation_server);
  let was_interrupted = session.interrupt_requested in
  let answers =
    request_user_input session
      (Codex_elicitation_surface.request_of_elicitation req)
  in
  session.interrupt_requested <- was_interrupted;
  match answers with
  | Some answers ->
      Codex_elicitation_surface.Elicitation_accept answers
  | None -> Codex_elicitation_surface.Elicitation_cancel
let set_composer_text session text =
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          composer =
            Codex_composer.sync_popup
              { chat.composer with
                editor = Codex_textarea.of_text text } } }

(* Forward reference: full input handler defined below,
   used during turns for slash dispatch + picker keys
   (entry 253: /permissions during a turn). *)
let turn_input_handler :
    (session -> Codex_terminal.input_event -> [ `Continue | `Quit ])
    ref =
  ref (fun _ _ -> `Continue)

(* Drain input during a blocking turn: Esc/Ctrl-C
   interrupt, typing edits the queued-message draft,
   Tab/Enter queues it for drain after the turn. Slash
   commands dispatch immediately and picker/surface keys
   route to the full handler. *)
let poll_input session =
  let rec drain () =
    match
      Codex_terminal.read_event_timeout session.reader ~timeout_ms:0
    with
    | None -> ()
    | Some Codex_terminal.Resize ->
        refresh_size session;
        paint session;
        drain ()
    | Some (Codex_terminal.Key ev) ->
        let open Codex_key in
        record_composer_activity session;
        if session.picker <> None || session.surface <> None then
          ignore (!turn_input_handler session (Codex_terminal.Key ev))
        else if ev = plain Esc || ev = with_ctrl (Char 'c') then
          session.interrupt_requested <- true
        else if ev.code = Tab || ev.code = Enter then (
          let draft =
            String.trim
              (Codex_composer.text session.app.chat.composer)
          in
          if
            ev.code = Enter && String.length draft > 1
            && draft.[0] = '/'
          then
            ignore
              (!turn_input_handler session (Codex_terminal.Key ev))
          else if draft <> "" then (
            session.queued_messages <-
              session.queued_messages @ [ draft ];
            set_composer_text session "";
            paint session))
        else if ev.code = Backspace then (
          let draft = Codex_composer.text session.app.chat.composer in
          if draft <> "" then
            set_composer_text session
              (String.sub draft 0 (String.length draft - 1));
          paint session)
        else
          (match ev.code with
           | Char c
             when ev.modifiers = no_mods
                  || ev.modifiers = shift ->
               set_composer_text session
                 (Codex_composer.text session.app.chat.composer
                  ^ String.make 1 c);
               paint session
           | Text t when ev.modifiers = no_mods ->
               set_composer_text session
                 (Codex_composer.text session.app.chat.composer
                  ^ t);
               paint session
           | _ -> ());
        drain ()
    | Some _ -> drain ()
  in
  drain ();
  session.spinner_frame <- session.spinner_frame + 1;
  set_title session true
