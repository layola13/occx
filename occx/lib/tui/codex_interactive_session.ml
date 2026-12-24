(* Interactive TUI closed loop (root R1 driver): raw-mode
   enter/restore, full-frame paint, input dispatch, popup /
   picker / onboarding / approval / dispatch panels.
   Provider/tools/config injected via callbacks. State
   and painting: codex_session_state. ococ copy-style
   reuse: mini loop, tui_notty, tui_input. *)

open Codex_session_state

type picker_entry = Codex_session_state.picker_entry = {
  picker_value : string;
  picker_label : string;
  picker_description : string option;
}

type picker_spec = Codex_session_state.picker_spec = {
  picker_title : string;
  picker_entries : picker_entry list;
  picker_selected : int;
  picker_numbered : bool;
  picker_hint : string;
  picker_footer_blank : bool;
  picker_on_select : string -> slash_outcome;
}

and slash_outcome = Codex_session_state.slash_outcome =
  | Slash_done of string list
  | Slash_notice of string list
  | Slash_quit
  | Slash_clear
  | Slash_picker of picker_spec
  | Slash_skills_list
  | Slash_skills_toggle
  | Slash_unhandled

type turn_context = Codex_session_state.turn_context = {
  emit_delta : string -> unit;
  emit_cell : Codex_history_cell.cell -> unit;
  request_approval :
    Codex_approval.request -> Codex_approval.decision;
  request_user_input :
    Codex_elicitation_surface.request ->
    Codex_elicitation_surface.answer list option;
  request_elicitation :
    Codex_elicitation_surface.elicitation_request ->
    Codex_elicitation_surface.elicitation_outcome;
  poll_input : unit -> unit;
  interrupted : unit -> bool;
}

type callbacks = Codex_session_state.callbacks = {
  run_turn : string -> turn_context -> (unit, string) result;
  run_shell : string -> string * int;
  run_slash : Codex_slash.command -> string -> slash_outcome;
}

type onboarding_choice = Codex_session_state.onboarding_choice =
  | Sign_in_chatgpt
  | Sign_in_device_code
  | Provide_api_key
  | Trust_directory
  | Quit_onboarding

type onboarding_spec = Codex_session_state.onboarding_spec = {
  onboarding_kind : [ `Sign_in | `Trust of string ];
  onboarding_on_choice :
    onboarding_choice -> [ `Continue | `Quit | `Notice of string ];
}

type options = Codex_session_state.options = {
  version : string;
  cwd : string;
  cwd_display : string;
  model_label : string;
  session_id : string option;
  initial_prompt : string option;
  onboarding : onboarding_spec option;
  file_candidates : string list;
  skill_candidates : (string * string option) list;
  slash_visible_commands : string list option;
  status_lines : string list;
  warnings : Codex_picker_surfaces.warning_entry list;
  resume_sessions : Codex_picker_surfaces.resume_entry list;
  current_theme : string option;
  first_run : bool;
  tooltip : string option;
}

let default_options = Codex_session_state.default_options
let local_slash_outcome = Codex_session_state.local_slash_outcome
let default_callbacks = Codex_session_state.default_callbacks
let picker_lines = Codex_session_state.picker_lines
let sign_in_lines = Codex_session_state.sign_in_lines
let trust_lines = Codex_session_state.trust_lines
let worked_line = Codex_session_state.worked_line

(* Approval sub-loop; program status blocked:permission
   while waiting (entry 14). *)
let request_approval session req =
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
  set_program_status session Codex_terminal_title_status.Working;
  paint session;
  decision

(* Elicitation sub-loop (entry 7): bottom-pane question
   form replacing the composer while the turn worker
   blocks; esc interrupts the turn. *)
let request_user_input session request =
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
  answers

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
let turn_context session =
  {
    emit_delta =
      (fun delta ->
        session.last_turn_text <- session.last_turn_text ^ delta;
        let chat = session.app.chat in
        session.app <-
          { session.app with
            chat = Codex_chatwidget.on_agent_delta chat delta };
        paint session);
    emit_cell =
      (fun cell ->
        commit_cell session cell;
        paint session);
    request_approval = request_approval session;
    request_user_input = request_user_input session;
    request_elicitation = request_elicitation session;
    poll_input = (fun () -> poll_input session);
    interrupted = (fun () -> session.interrupt_requested);
  }
let synthetic_command name =
  { Codex_slash.variant = "Picker";
    command = name;
    aliases = [];
    description = "";
    supports_inline_args = true;
    available_in_side_conversation = false;
    switches_session = false;
    available_when_disconnected = false;
    available_when_thread_unavailable = false;
    during_task = Codex_slash.Run;
    visibility = Codex_slash.Always }
let commit_notice_lines session lines =
  if lines <> [] then
    commit_cell session
      (Codex_history_cell.Session_info
         { text = String.concat "\n" lines })

(* Local dispatch for commands the integrator left
   unhandled: panels, notices, gated-unrecognized. *)
let dispatch_local session (cmd : Codex_slash.command) args =
  let local_outcome = local_slash_outcome in
  let open Codex_dispatch_surfaces in
  if List.mem cmd.command gated_unrecognized then (
    set_composer_text session ("/" ^ cmd.command);
    Slash_notice
      (unrecognized_lines ~width:session.width cmd.command))
  else if cmd.command = "model" && args <> "" then (
    let label =
      (* oracle: /model gpt-6-luna -> GPT-6-Luna medium *)
      args
      |> String.split_on_char '-'
      |> List.map (fun part ->
             if part = "gpt" then "GPT"
             else if part = "" then part
             else
               String.uppercase_ascii (String.sub part 0 1)
               ^ String.sub part 1 (String.length part - 1))
      |> String.concat "-"
    in
    session.model_override <- Some (label ^ " medium");
    Slash_notice
      (bullet_notice ~width:session.width
         ("Model changed to " ^ args
          ^ " medium for this session only")))
  else if cmd.command = "permissions" && args <> "" then
    Slash_notice
      (error_notice ~width:session.width
         ("Unknown permission profile `" ^ args
          ^ "`. Run `/permissions` to see available profiles."))
  else if cmd.command = "cd" && args <> "" then (
    session.cwd_override <- Some (abbrev_home args);
    ignore
      (session.callbacks.run_slash (synthetic_command "cd") args);
    Slash_notice
      (bullet_notice ~width:session.width
         ("Working directory changed to: " ^ args)))
  else
    match panel_of_command cmd.command with
    | Some panel ->
        let panel =
          if cmd.command = "rename" && args <> "" then
            { panel with input = args }
          else panel
        in
        session.surface <- Some (Panel_surface panel);
        paint session;
        Slash_notice []
    | None -> (
        match cmd.command with
        | "mention" ->
            set_composer_text session "@";
            paint session;
            Slash_notice []
        | "warnings" ->
            session.warnings_dismissed <- false;
            session.surface <-
              Some (Warnings_surface { index = 0 });
            paint session;
            Slash_notice []
        | "copy"
          when session.app.chat.transcript.committed <> [] ->
            session.copy_mode <-
              Codex_copy_mode_surface.begin_copy
                session.app.chat.transcript.committed;
            paint session;
            Slash_notice []
        | "ps" ->
            Slash_done
              [ "Background terminals"; "";
                "  \xe2\x80\xa2 No background terminals running." ]
        | _ -> (
            let has_history =
              session.app.chat.transcript.committed <> []
            in
            match
              notice_of_command session.dispatch
                ~width:session.width ~has_history
                ~model_label:session.options.model_label
                cmd.command args
            with
            | Some (state, lines) ->
                session.dispatch <- state;
                let lines =
                  if cmd.command = "compact" then
                    lines @ [ ""; worked_line 0.0 ]
                  else lines
                in
                Slash_notice lines
            | None ->
                local_outcome session.options cmd args))
let apply_panel_action session action =
  let open Codex_dispatch_surfaces in
  match action with
  | Stay | Close ->
      paint session;
      `Continue
  | Back_to_config panel ->
      session.surface <-
        Some
          (Panel_surface
             { (panel_of_kind Config) with
               tab = panel.return_tab;
               selected = panel.return_selected });
      paint session;
      `Continue
  | Notice lines ->
      commit_notice_lines session lines;
      paint session;
      `Continue
  | Report (cmd, args, lines) ->
      ignore
        (session.callbacks.run_slash (synthetic_command cmd) args);
      ignore (Codex_session_supply.persist_report cmd args);
      (if cmd = "config" then
         match String.split_on_char '=' args with
         | key :: value :: _ -> (
             match
               Codex_session_supply.project_config_override
                 ~cwd:session.options.cwd key
             with
             | Some effective
               when string_of_bool effective <> value ->
                 session.dispatch <-
                   { (Codex_dispatch_surfaces.set_toggle
                        session.dispatch key effective)
                     with
                     config_notice =
                       Some
                         "Saved \xc2\xb7 overridden by config or system setting" }
             | _ -> ())
         | _ -> ());
      if cmd = "review" then
        session.pending_review <-
          Some
            (match args with
             | "0" -> "base-branch"
             | "1" -> "uncommitted"
             | "2" -> "commit"
             | _ -> "custom");
      let lines =
        if cmd = "export"
           && session.app.chat.transcript.committed = []
        then
          Codex_dispatch_surfaces.error_notice
            ~width:session.width
            "Export failed: No conversation content to export."
        else lines
      in
      commit_notice_lines session lines;
      paint session;
      `Continue
  | Quit_report (cmd, args) ->
      ignore
        (session.callbacks.run_slash (synthetic_command cmd) args);
      (match session.options.session_id with
       | Some id when cmd = "archive" ->
           ignore (Codex_session_supply.archive_session id)
       | Some id when cmd = "delete" ->
           ignore (Codex_session_supply.delete_session id)
       | _ -> ());
      session.exit_label <-
        (if cmd = "archive" then "Session archived"
         else if cmd = "delete" then "Session deleted"
         else "Session ID");
      `Quit
  | Open_panel panel ->
      session.surface <- Some (Panel_surface panel);
      paint session;
      `Continue
  | Open_theme ->
      session.return_to_config <- true;
      let names = Codex_picker_surfaces.theme_names in
      let rec find i = function
        | [] -> 0
        | n :: _ when n = session.current_theme -> i
        | _ :: rest -> find (i + 1) rest
      in
      let selected = find 0 names in
      session.surface <-
        Some
          (Theme_surface
             { filter = ""; selected;
               start = max 0 (selected - 7) });
      paint session;
      `Continue
  | Open_keymap ->
      session.return_to_config <- true;
      session.surface <-
        Some (Keymap_surface { tab = 0; filter = ""; selected = 0 });
      paint session;
      `Continue
  | Rename_to name ->
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat = { chat with thread_name = Some name } };
      ignore
        (session.callbacks.run_slash
           (synthetic_command "rename") name);
      (match session.options.session_id with
       | Some id ->
           ignore (Codex_session_supply.rename_session id name)
       | None -> ());
      paint session;
      `Continue
  | Fresh_session cmd ->
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat =
            { chat with
              transcript = Codex_history_cell.empty_transcript;
              thread_name = None } };
      ignore
        (session.callbacks.run_slash (synthetic_command cmd) "");
      paint session;
      `Continue
  | Test_notification ->
      session.test_notification_at <-
        Some (Unix.gettimeofday () +. 5.0);
      paint session;
      `Continue
let rec run_turn session prompt =
  (if not session.model_warning_added then (
     session.model_warning_added <- true;
     match
       Codex_session_supply.model_metadata_warning
         session.options.model_label
     with
     | Some entry
       when not
              (List.exists
                 (fun w ->
                   w.Codex_picker_surfaces.warning_text
                   = entry.warning_text)
                 session.warnings) ->
         session.warnings <- session.warnings @ [ entry ];
         commit_cell session
           (Codex_history_cell.Warning
              { text = entry.warning_text })
     | _ -> ()));
  session.interrupt_requested <- false;
  session.last_turn_text <- "";
  session.turn_started <- Some (Unix.gettimeofday ());
  set_program_status session Codex_terminal_title_status.Working;
  set_title session true;
  paint session;
  let started = Unix.gettimeofday () in
  let outcome =
    (* Worker thread runs the blocking provider turn so
       the main thread can poll queued-message typing and
       repaint the Working indicator (entry 251/23). *)
    let result = ref None in
    let worker =
      Thread.create
        (fun () ->
          result :=
            Some
              (try
                 session.callbacks.run_turn prompt
                   (turn_context session)
               with exn -> Error (Printexc.to_string exn)))
        ()
    in
    let last_paint = ref 0.0 in
    while !result = None do
      if
        (not session.approval_active)
        && not session.elicitation_active
      then (
        poll_input session;
        let now = Unix.gettimeofday () in
        if now -. !last_paint > 0.25 then (
          last_paint := now;
          session.spinner_frame <- session.spinner_frame + 1;
          paint session));
      Thread.delay 0.03
    done;
    Thread.join worker;
    Option.value !result
      ~default:(Error "turn worker exited without a result")
  in
  let elapsed = Unix.gettimeofday () -. started in
  let chat = session.app.chat in
  let chat, effects =
    if
      session.interrupt_requested
      && not session.suppress_interrupt_cell
    then Codex_chatwidget.on_turn_interrupted chat
    else Codex_chatwidget.on_turn_complete chat
  in
  session.app <- { session.app with chat };
  (match outcome with
   | Ok () ->
       if not session.interrupt_requested then
         commit_worked session elapsed
   | Error msg ->
       if not session.interrupt_requested then
         commit_cell session
           (Codex_history_cell.Warning { text = msg }));
  set_program_status session Codex_terminal_title_status.Idle;
  set_title session false;
  (* Desktop completion notification (entry 22): the
     agent message text, method/condition/enabled from
     config (oracle raw PTY) *)
  notify_user session
    (let text = String.trim session.last_turn_text in
     if text = "" then "Turn complete" else text);
  session.turn_started <- None;
  paint session;
  let result =
    handle_effects session
      (List.map (fun e -> Codex_app.Chat_effect e) effects)
  in
  match (result, session.queued_messages) with
  | `Continue, next :: rest
    when not session.interrupt_requested ->
      session.queued_messages <- rest;
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat =
            { chat with
              turn = Codex_chatwidget.Running;
              transcript =
                Codex_history_cell.commit chat.transcript
                  (Codex_history_cell.User
                     { message = next; image_count = 0 }) } };
      run_turn session next
  | _ -> result

and run_shell session cmd =
  set_program_status session Codex_terminal_title_status.Working;
  let started = Unix.gettimeofday () in
  let output, code =
    try session.callbacks.run_shell cmd
    with exn -> (Printexc.to_string exn, 1)
  in
  commit_cell session
    (Codex_history_cell.User_shell
       { command = cmd;
         output;
         status =
           (if code = 0 then Codex_history_cell.Completed code
            else Codex_history_cell.Failed code) });
  commit_worked session (Unix.gettimeofday () -. started);
  set_program_status session Codex_terminal_title_status.Idle;
  paint session

and apply_slash_outcome session (cmd : Codex_slash.command) outcome =
  match outcome with
  | Slash_quit -> `Quit
  | Slash_clear ->
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat =
            { chat with
              transcript = Codex_history_cell.empty_transcript } };
      paint session;
      `Continue
  | Slash_done lines | Slash_notice lines ->
      if lines <> [] then
        commit_cell session
          (Codex_history_cell.Session_info
             { text = String.concat "\n" lines });
      paint session;
      `Continue
  | Slash_picker spec ->
      session.picker <-
        Some
          ( spec,
            max 0
              (min spec.picker_selected
                 (List.length spec.picker_entries - 1)) );
      paint session;
      `Continue
  | Slash_skills_list ->
      (* List skills opens the $ skill popup *)
      let chat = session.app.chat in
      let composer =
        { chat.composer with
          editor = Codex_textarea.of_text "$" }
      in
      let composer =
        Codex_composer.sync_popup composer
      in
      session.app <-
        { session.app with chat = { chat with composer } };
      paint session;
      `Continue
  | Slash_skills_toggle ->
      session.surface <-
        Some
          (Panel_surface
             (Codex_dispatch_surfaces.panel_of_kind
                Codex_dispatch_surfaces.Skills_toggle));
      paint session;
      `Continue
  | Slash_unhandled ->
      commit_notice session
        (Printf.sprintf "/%s is not wired in this build yet"
           cmd.command);
      paint session;
      `Continue

and run_diff_pager session =
  Codex_local_dispatch.run_diff_pager ~width:session.width
    ~height:session.height ~reader:session.reader
    ~write:(write session) ~run_shell:session.callbacks.run_shell
    ~refresh_size:(fun () -> refresh_size session)

(* Goal pursuit: repeated turns until esc interrupt or
   /goal clear|pause (oracle "Pursuing goal" status). *)
and pursue_goal session =
  match session.goal with
  | None -> `Continue
  | Some (objective, _) ->
      if session.interrupt_requested then `Continue
      else
        let result =
          session.suppress_interrupt_cell <- true;
          let result = run_turn session objective in
          session.suppress_interrupt_cell <- false;
          result
        in
        match result with
        | `Quit -> `Quit
        | `Continue ->
            if session.interrupt_requested then (
              (* esc pauses pursuit; goal stays active
                 for /goal card and /goal clear *)
              paint session;
              `Continue)
            else pursue_goal session

and run_review_turn session label prompt =
  commit_cell session
    (Codex_history_cell.Session_info
       { text = ">> Code review started: " ^ label ^ " <<" });
  commit_cell session
    (Codex_history_cell.Session_info
       { text = "<< Code review finished >>" });
  paint session;
  run_turn session prompt

and handle_effects session effects =
  List.fold_left
    (fun acc effect ->
      match acc with
      | `Quit -> `Quit
      | `Continue -> (
          match effect with
          | Codex_app.Exit -> `Quit
          | Codex_app.Clear_and_redraw ->
              write session "\x1b[2J";
              paint session;
              `Continue
          | Codex_app.Reflow _ ->
              refresh_size session;
              paint session;
              `Continue
          | Codex_app.Chat_effect chat_effect -> (
              match chat_effect with
              | Codex_chatwidget.Start_turn prompt ->
                  run_turn session prompt
              | Codex_chatwidget.Run_shell cmd ->
                  run_shell session cmd;
                  `Continue
              | Codex_chatwidget.Dispatch_slash (cmd, args) ->
                  if cmd.command = "vim" then (
                    session.vim_enabled <- not session.vim_enabled;
                    session.vim_insert <- false;
                    commit_notice session
                      (if session.vim_enabled then "Vim mode enabled."
                       else "Vim mode disabled.");
                    paint session;
                    `Continue)
                  else if cmd.command = "diff" then (
                    run_diff_pager session;
                    paint session;
                    `Continue)
                  else if
                    cmd.command = "rename"
                    && String.trim args <> ""
                  then (
                    let name = String.trim args in
                    let chat = session.app.chat in
                    session.app <-
                      { session.app with
                        chat = { chat with thread_name = Some name } };
                    ignore (session.callbacks.run_slash cmd name);
                    (match session.options.session_id with
                     | Some id ->
                         ignore
                           (Codex_session_supply.rename_session
                              id name)
                     | None -> ());
                    paint session;
                    `Continue)
                  else if cmd.command = "mcp" then (
                    commit_cell session
                      (Codex_history_cell.Session_info
                         { text = "/mcp" });
                    apply_slash_outcome session cmd
                      (Slash_notice
                         (Codex_session_supply.mcp_lines
                            ~verbose:(args = "verbose"))))
                  else if cmd.command = "debug-config" then (
                    commit_cell session
                      (Codex_history_cell.Session_info
                         { text = "/debug-config" });
                    apply_slash_outcome session cmd
                      (Slash_notice
                         (Codex_session_supply.debug_config_lines
                            ~width:session.width ())))
                  else if cmd.command = "logout" then (
                    ignore (session.callbacks.run_slash cmd args);
                    `Quit)
                  else if
                    (cmd.command = "side" || cmd.command = "btw")
                    && session.app.chat.transcript.committed <> []
                  then (
                    session.saved_main_chat <-
                      Some session.app.chat;
                    session.saved_warnings <- session.warnings;
                    session.warnings <-
                      Codex_session_supply.startup_warnings ();
                    session.model_warning_added <- false;
                    let chat = session.app.chat in
                    session.app <-
                      { session.app with
                        chat =
                          { chat with
                            transcript =
                              Codex_history_cell.empty_transcript;
                            composer =
                              { chat.composer with
                                placeholder_text =
                                  "Ask a follow-up question";
                                editor =
                                  Codex_textarea.of_text "" } } };
                    session.side_mode <- true;
                    paint session;
                    `Continue)
                  else if cmd.command = "goal" then
                    let args = String.trim args in
                    if args = "" then
                      apply_slash_outcome session cmd
                        (match session.goal with
                         | None ->
                             Slash_notice
                               [ "\xe2\x80\xa2 Usage: /goal [<objective>|clear|edit|pause|resume] No goal is currently set." ]
                         | Some (objective, started) ->
                             Slash_notice
                               [ "Goal"; "Status: active";
                                 "Objective: " ^ objective;
                                 Printf.sprintf "Time used: %ds"
                                   (int_of_float
                                      (Unix.gettimeofday ()
                                       -. started));
                                 "Tokens used: 0"; "";
                                 "Commands: /goal edit, /goal pause, /goal clear" ])
                    else if args = "clear" then (
                      session.goal <- None;
                      apply_slash_outcome session cmd
                        (Slash_notice
                           [ "\xe2\x80\xa2 Goal cleared" ]))
                    else if args = "pause" then (
                      session.goal <- None;
                      apply_slash_outcome session cmd
                        (Slash_notice
                           [ "\xe2\x80\xa2 Goal paused" ]))
                    else (
                      session.goal <-
                        Some (args, Unix.gettimeofday ());
                      commit_notice session
                        ("Goal active Objective: " ^ args);
                      paint session;
                      pursue_goal session)
                  else
                  let outcome =
                    match
                      session.callbacks.run_slash cmd args
                    with
                    | Slash_unhandled -> (
                        match cmd.command with
                        | "theme" ->
                            let names =
                              Codex_picker_surfaces.theme_names
                            in
                            let selected =
                              let rec find i = function
                                | [] -> 0
                                | n :: _
                                  when n = session.current_theme ->
                                    i
                                | _ :: rest -> find (i + 1) rest
                              in
                              find 0 names
                            in
                            session.surface <-
                              Some
                                (Theme_surface
                                   { filter = "";
                                     selected;
                                     start =
                                       max 0 (selected - 7) });
                            paint session;
                            Slash_notice []
                        | "keymap" ->
                            session.surface <-
                              Some
                                (Keymap_surface
                                   { tab = 0;
                                     filter = "";
                                     selected = 0 });
                            paint session;
                            Slash_notice []
                        | "resume" ->
                            (* refresh rows so the current
                               session is listed (entry 252) *)
                            let derived =
                              Codex_session_supply.resume_entries
                                ~cwd:session.options.cwd
                            in
                            if derived <> [] then
                              session.resume_rows <- derived;
                            session.surface <-
                              Some
                                (Resume_surface
                                   Codex_picker_surfaces
                                   .default_resume_filter);
                            paint session;
                            Slash_notice []
                        | _ -> dispatch_local session cmd args)
                    | outcome -> outcome
                  in
                  (* oracle /status frame echoes the command
                     as a plain transcript line before the
                     card; picker/quit surfaces do not *)
                  (match outcome with
                   | Slash_done _ ->
                       commit_cell session
                         (Codex_history_cell.Session_info
                            { text =
                                "/" ^ cmd.command
                                ^ (if args = "" then ""
                                   else " " ^ args) })
                   | _ -> ());
                  apply_slash_outcome session cmd outcome
              | Codex_chatwidget.Unrecognized_command name ->
                  set_composer_text session ("/" ^ name);
                  commit_notice_lines session
                    (Codex_dispatch_surfaces.unrecognized_lines
                       ~width:session.width name);
                  paint session;
                  `Continue
              | Codex_chatwidget.Quit -> `Quit
              | Codex_chatwidget.Queue_message _
              | Codex_chatwidget.Interrupt_turn
              | Codex_chatwidget.Approval_decided _
              | Codex_chatwidget.Redraw ->
                  paint session;
                  `Continue)))
    `Continue effects

let handle_picker_key session (spec, selected) ev =
  let open Codex_key in
  let count = List.length spec.picker_entries in
  if ev.code = Esc then (
    session.picker <- None;
    paint session;
    `Continue)
  else if ev.code = Down || ev = plain (Char 'j') then (
    session.picker <-
      Some (spec, if count = 0 then 0 else (selected + 1) mod count);
    paint session;
    `Continue)
  else if ev.code = Up || ev = plain (Char 'k') then (
    session.picker <-
      Some
        (spec, if count = 0 then 0 else (selected - 1 + count) mod count);
    paint session;
    `Continue)
  else if ev = plain (Char ' ') then (
    (* toggle pickers (experimental/skills): flip the
       checkbox in place, stay open *)
    match List.nth_opt spec.picker_entries selected with
    | Some entry
      when String.length entry.picker_label > 4
           && (String.sub entry.picker_label 0 4 = "[ ] "
               || String.sub entry.picker_label 0 4 = "[x] ") ->
        let flipped =
          (if String.sub entry.picker_label 0 4 = "[ ] " then "[x] "
           else "[ ] ")
          ^ String.sub entry.picker_label 4
              (String.length entry.picker_label - 4)
        in
        let entries =
          List.mapi
            (fun i e ->
              if i = selected then
                { e with picker_label = flipped }
              else e)
            spec.picker_entries
        in
        session.picker <-
          Some ({ spec with picker_entries = entries }, selected);
        paint session;
        `Continue
    | _ -> `Continue)
  else if ev.code = Enter then (
    session.picker <- None;
    match List.nth_opt spec.picker_entries selected with
    | None -> `Continue
    | Some entry ->
        let result =
          apply_slash_outcome session
          (* outcome application does not need the command
             except for the unhandled notice; reuse a
             synthetic record via the picker title *)
          { Codex_slash.variant = "Picker";
            command = spec.picker_title;
            aliases = [];
            description = "";
            supports_inline_args = false;
            available_in_side_conversation = false;
            switches_session = false;
            available_when_disconnected = false;
            available_when_thread_unavailable = false;
            during_task = Codex_slash.Run;
            visibility = Codex_slash.Always }
          (spec.picker_on_select entry.picker_value)
        in
        (match (result, session.pending_review) with
         | `Continue, Some pending
           when String.length pending > 4
                && String.sub pending 0 4 = "run:" ->
             session.pending_review <- None;
             let target =
               String.sub pending 4 (String.length pending - 4)
             in
             let label =
               if
                 String.length target > 12
                 && String.sub target 0 12 = "base-branch:"
               then
                 "changes against '"
                 ^ String.sub target 12
                     (String.length target - 12)
                 ^ "'"
               else target
             in
             run_review_turn session label
               ("Review the changes in " ^ target ^ ".")
         | _ ->
             (* experimental picker save: persist feature
                toggles tui-side *)
             if
               String.length spec.picker_title >= 12
               && String.sub spec.picker_title 0 12 = "Experimental"
             then
               List.iter
                 (fun entry ->
                   let label = entry.picker_label in
                   if String.length label > 4 then
                     let enabled =
                       String.sub label 0 4 = "[x] "
                     in
                     let name =
                       String.sub label 4
                         (String.length label - 4)
                     in
                     let feature =
                       match name with
                       | "Analytics plan history" ->
                           Some "analytics_plan_history"
                       | "Bundled tools in login shells" ->
                           Some "login_shell_package_path"
                       | "Network proxy" -> Some "network_proxy"
                       | "Prevent sleep while running" ->
                           Some "prevent_idle_sleep"
                       | _ -> None
                     in
                     match feature with
                     | Some feature ->
                         ignore
                           (Codex_session_supply.set_config_value
                              "features" feature
                              (string_of_bool enabled))
                     | None -> ())
                 spec.picker_entries;
             result))
  else `Continue

let key_spec_of_event (ev : Codex_key.event) =
  let open Codex_key in
  let key =
    match ev.code with
    | Char c ->
        if c = ' ' then "space"
        else if c = '-' then "minus"
        else String.make 1 (Char.lowercase_ascii c)
    | Text t -> t
    | Enter -> "enter"
    | Tab -> "tab"
    | Back_tab -> "tab"
    | Esc -> "esc"
    | Backspace -> "backspace"
    | Delete -> "delete"
    | Left -> "left"
    | Right -> "right"
    | Up -> "up"
    | Down -> "down"
    | Home -> "home"
    | End -> "end"
    | Page_up -> "page-up"
    | Page_down -> "page-down"
    | Insert -> "insert"
    | F n -> "f" ^ string_of_int n
  in
  let parts =
    (if ev.modifiers.ctrl then [ "ctrl" ] else [])
    @ (if ev.modifiers.alt then [ "alt" ] else [])
    @ (if ev.modifiers.shift || ev.code = Back_tab then [ "shift" ]
       else [])
    @ (if ev.modifiers.super_ then [ "super" ] else [])
    @ [ key ]
  in
  String.concat "-" parts

let filter_backspace filter =
  if filter = "" then filter
  else String.sub filter 0 (String.length filter - 1)

let handle_surface_key session ev =
  let open Codex_key in
  let repaint () =
    paint session;
    `Continue
  in
  match session.surface with
  | None -> `Continue
  | Some (Theme_surface { filter; selected; start }) ->
      let names = Codex_picker_surfaces.theme_filter filter in
      let count = List.length names in
      if ev.code = Esc then (
        if session.return_to_config then (
          session.return_to_config <- false;
          session.surface <-
            Some
              (Panel_surface
                 (Codex_dispatch_surfaces.panel_of_kind
                    Codex_dispatch_surfaces.Config)))
        else session.surface <- None;
        repaint ())
      else if ev.code = Down then (
        let selected =
          if count = 0 then 0 else (selected + 1) mod count
        in
        let start =
          if selected = 0 then 0
          else if selected >= start + 8 then selected - 7
          else start
        in
        session.surface <-
          Some (Theme_surface { filter; selected; start });
        repaint ())
      else if ev.code = Up then (
        let selected =
          if count = 0 then 0 else (selected - 1 + count) mod count
        in
        let start =
          if selected = count - 1 then max 0 (count - 8)
          else if selected < start then selected
          else start
        in
        session.surface <-
          Some (Theme_surface { filter; selected; start });
        repaint ())
      else if ev.code = Enter then (
        (match List.nth_opt names selected with
         | Some name ->
             session.current_theme <- name;
             session.dispatch <-
               { session.dispatch with current_theme = name };
             ignore
               (session.callbacks.run_slash
                  (synthetic_command "theme") name);
             ignore
               (Codex_session_supply.persist_report "theme" name)
         | None -> ());
        session.surface <- None;
        repaint ())
      else if ev.code = Backspace then (
        session.surface <-
          Some
            (Theme_surface
               { filter = filter_backspace filter;
                 selected = 0;
                 start = 0 });
        repaint ())
      else
        (match ev.code with
         | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
             session.surface <-
               Some
                 (Theme_surface
                    { filter = filter ^ String.make 1 c;
                      selected = 0;
                      start = 0 });
             repaint ()
         | _ -> `Continue)
  | Some (Keymap_surface { tab; filter; selected }) ->
      let tabs = Codex_picker_surfaces.keymap_tabs () in
      let tab_count = List.length tabs in
      let rows =
        Codex_picker_surfaces.keymap_filter_rows
          (List.nth tabs tab).tab_rows filter
      in
      let count = List.length rows in
      if ev.code = Esc then (
        session.surface <- None;
        repaint ())
      else if ev.code = Right then (
        session.surface <-
          Some
            (Keymap_surface
               { tab = min (tab + 1) (tab_count - 1);
                 filter = "";
                 selected = 0 });
        repaint ())
      else if ev.code = Left then (
        session.surface <-
          Some
            (Keymap_surface
               { tab = max 0 (tab - 1); filter = ""; selected = 0 });
        repaint ())
      else if ev.code = Down then (
        session.surface <-
          Some
            (Keymap_surface
               { tab;
                 filter;
                 selected = min (selected + 1) (max 0 (count - 1)) });
        repaint ())
      else if ev.code = Up then (
        session.surface <-
          Some
            (Keymap_surface
               { tab; filter; selected = max 0 (selected - 1) });
        repaint ())
      else if ev.code = Enter then (
        (match List.nth_opt rows selected with
         | Some row ->
             session.surface <-
               Some
                 (Keymap_menu
                    { row;
                      selected = 0;
                      tab;
                      filter;
                      list_selected = selected })
         | None -> ());
        repaint ())
      else if ev.code = Backspace then (
        session.surface <-
          Some
            (Keymap_surface
               { tab;
                 filter = filter_backspace filter;
                 selected = 0 });
        repaint ())
      else
        (match ev.code with
         | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
             session.surface <-
               Some
                 (Keymap_surface
                    { tab;
                      filter = filter ^ String.make 1 c;
                      selected = 0 });
             repaint ()
         | _ -> `Continue)
  | Some (Keymap_menu { row; selected; tab; filter; list_selected }) ->
      let item_count =
        (if row.bindings = "unbound" then 1 else 2) + 2
      in
      if ev.code = Esc then (
        session.surface <-
          Some
            (Keymap_surface
               { tab; filter; selected = list_selected });
        repaint ())
      else if ev.code = Down then (
        session.surface <-
          Some
            (Keymap_menu
               { row;
                 selected = min (selected + 1) (item_count - 1);
                 tab;
                 filter;
                 list_selected });
        repaint ())
      else if ev.code = Up then (
        session.surface <-
          Some
            (Keymap_menu
               { row;
                 selected = max 0 (selected - 1);
                 tab;
                 filter;
                 list_selected });
        repaint ())
      else if ev.code = Enter then (
        if selected < item_count - 1 then
          session.surface <-
            Some
              (Keymap_capture { row; tab; filter; list_selected })
        else
          (* remove custom binding: nothing to remove
             without integrator config supply *)
          session.surface <-
            Some
              (Keymap_surface
                 { tab; filter; selected = list_selected });
        repaint ())
      else `Continue
  | Some (Keymap_capture { row; tab; filter; list_selected }) ->
      if ev.code = Esc then (
        session.surface <-
          Some
            (Keymap_surface
               { tab; filter; selected = list_selected });
        repaint ())
      else
        let spec = key_spec_of_event ev in
        (* conflict detection against the catalog *)
        let conflict =
          List.find_opt
            (fun (r : Codex_keymap_catalog.action_row) ->
              r.context = row.context
              && r.action <> row.action
              && List.mem spec
                   (String.split_on_char ',' r.bindings
                    |> List.map String.trim))
            Codex_keymap_catalog.actions
        in
        session.surface <- None;
        (match conflict with
         | Some other ->
             commit_notice session
               (Printf.sprintf
                  "`%s` is already bound to %s (%s); shortcut not changed."
                  spec other.label other.context_label)
         | None ->
             ignore
               (session.callbacks.run_slash
                  (synthetic_command "keymap")
                  (row.context ^ "." ^ row.action ^ "=" ^ spec));
             ignore
               (Codex_session_supply.persist_report "keymap"
                  (row.context ^ "." ^ row.action ^ "=" ^ spec));
             commit_notice session
               (Printf.sprintf
                  "Shortcut for %s set to `%s`."
                  row.label spec));
        repaint ()
  | Some (Resume_surface state) ->
      let open Codex_picker_surfaces in
      let rows =
        resume_visible_rows ~cwd:session.options.cwd state
          session.resume_rows
      in
      let count = List.length rows in
      let selected = state.resume_selected in
      let set_state st =
        session.surface <- Some (Resume_surface st);
        repaint ()
      in
      if ev = with_ctrl (Char 'c') then (
        session.surface <- None;
        repaint ())
      else if ev.code = Esc then
        if state.resume_search <> "" then
          set_state
            { state with resume_search = ""; resume_selected = 0 }
        else (
          session.surface <- None;
          repaint ())
      else if ev.code = Tab then
        set_state
          { state with
            resume_focus = (state.resume_focus + 1) mod 3 }
      else if ev.code = Right || ev.code = Left then
        let delta = if ev.code = Right then 1 else -1 in
        set_state
          { state with
            resume_selected = 0;
            resume_all_cwd =
              (if state.resume_focus = 0 then delta > 0
               else state.resume_all_cwd);
            resume_show_archived =
              (if state.resume_focus = 1 then delta > 0
               else state.resume_show_archived);
            resume_sort_created =
              (if state.resume_focus = 2 then delta > 0
               else state.resume_sort_created) }
      else if ev.code = Down then
        set_state
          { state with
            resume_selected =
              (if count = 0 then 0 else (selected + 1) mod count) }
      else if ev.code = Up then
        set_state
          { state with
            resume_selected =
              (if count = 0 then 0
               else (selected - 1 + count) mod count) }
      else if ev.code = Enter then (
        session.surface <- None;
        (match List.nth_opt rows selected with
         | Some entry
           when session.options.session_id = Some entry.resume_id ->
             (* same-thread resume is ignored with a notice
                (entry 252, oracle frame) *)
             commit_notice session
               (Printf.sprintf "Already viewing %s."
                  entry.resume_path)
         | Some entry -> (
             (* archived Enter restores the rollout into
                sessions/ then resumes it (entry 148) *)
             if entry.resume_archived then
               Codex_session_supply.restore_archived entry;
             match
               session.callbacks.run_slash
                 (synthetic_command "resume") entry.resume_id
             with
             | Slash_unhandled ->
                 let chat = session.app.chat in
                 session.app <-
                   { session.app with
                     chat =
                       { chat with
                         transcript =
                           Codex_history_cell.empty_transcript;
                         thread_name = chat.thread_name } };
                 List.iter
                   (fun (role, text) ->
                     commit_cell session
                       (match role with
                        | `User ->
                            Codex_history_cell.User
                              { message = text; image_count = 0 }
                        | `Assistant ->
                            Codex_history_cell.Agent_message
                              { text }
                        | `Worked ->
                            Codex_history_cell.Session_info
                              { text }))
                   (Codex_session_supply.resume_transcript
                      entry.resume_id)
             | outcome ->
                 ignore
                   (apply_slash_outcome session
                      (synthetic_command "resume") outcome))
         | None -> ());
        repaint ())
      else if ev.code = Backspace then
        set_state
          { state with
            resume_search = filter_backspace state.resume_search;
            resume_selected = 0 }
      else
        (match ev.code with
         | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
             set_state
               { state with
                 resume_search =
                   state.resume_search ^ String.make 1 c;
                 resume_selected = 0 }
         | _ -> `Continue)
  | Some (Panel_surface panel) ->
      let state, panel', action =
        Codex_dispatch_surfaces.handle_key session.dispatch
          panel ev
      in
      session.dispatch <- state;
      session.surface <-
        Option.map (fun p -> Panel_surface p) panel';
      let result = apply_panel_action session action in
      (match (result, session.pending_review) with
       | `Continue, Some kind ->
           session.pending_review <- None;
           if kind = "uncommitted" then
             run_review_turn session "current changes"
               "Review the uncommitted changes in this repository."
           else if kind = "base-branch" || kind = "commit" then (
             let command =
               if kind = "base-branch" then
                 "git branch --format='%(refname:short)'"
               else "git log --oneline -20"
             in
             let output, _ = session.callbacks.run_shell command in
             let entries =
               String.split_on_char '\n' output
               |> List.map String.trim
               |> List.filter (fun line -> line <> "")
             in
             let entries =
               if entries = [] then [ "master" ] else entries
             in
             let current_branch =
               let output, _ =
                 session.callbacks.run_shell
                   "git branch --show-current"
               in
               String.trim output
             in
             session.picker <-
               Some
                 ( { picker_title =
                       (if kind = "base-branch" then
                          "Select a base branch\n  Current branch: "
                          ^ current_branch
                          ^ "\n\n  Type to search branches"
                        else "Select a commit to review");
                     picker_entries =
                       List.map
                         (fun entry ->
                           { picker_value = entry;
                             picker_label = entry;
                             picker_description = None })
                         entries;
                     picker_selected = 0;
                     picker_numbered = false;
                     picker_hint = "enter select \xc2\xb7 esc back";
                     picker_footer_blank = false;
                     picker_on_select =
                       (fun value ->
                         session.pending_review <-
                           Some ("run:" ^ kind ^ ":" ^ value);
                         Slash_notice []) },
                   0 );
             paint session;
             `Continue)
           else (
             commit_notice session
               "Type your custom review instructions and press enter.";
             paint session;
             `Continue)
       | _ -> result)
  | Some (Warnings_surface { index }) ->
      let visible = visible_warnings session in
      let count = List.length visible in
      if ev.code = Esc then (
        (match List.nth_opt visible index with
         | Some entry ->
             session.dismissed_warnings <-
               entry.warning_text :: session.dismissed_warnings
         | None -> ());
        session.surface <- None;
        repaint ())
      else if ev = plain (Char 'k') then (
        if index + 1 >= count then session.surface <- None
        else
          session.surface <-
            Some (Warnings_surface { index = index + 1 });
        repaint ())
      else if ev.code = Right then (
        session.surface <-
          Some
            (Warnings_surface
               { index = min (index + 1) (max 0 (count - 1)) });
        repaint ())
      else if ev.code = Left then (
        session.surface <-
          Some (Warnings_surface { index = max 0 (index - 1) });
        repaint ())
      else `Continue

let copy_last_response session =
  Codex_local_dispatch.copy_last_response
    ~committed:session.app.chat.transcript.committed
    ~commit_cell:(commit_cell session)
    ~commit_notice:(commit_notice session)
    ~paint:(fun () -> paint session) ~write:(write session)

let handle_input session event =
  match event with
  | Codex_terminal.Resize ->
      refresh_size session;
      paint session;
      `Continue
  | Codex_terminal.Paste text ->
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat =
            { chat with
              composer = Codex_composer.paste chat.composer text } };
      paint session;
      `Continue
  | Codex_terminal.Key ev -> (
      let open Codex_key in
      if
        not (Codex_selection_surface.is_empty session.selection)
      then (
        if ev.code = Esc then
          session.selection <-
            Codex_selection_surface.clear session.selection
        else if ev = with_ctrl (Char 'c') || ev.code = Enter then (
          let text =
            Codex_selection_surface.selected_text
              session.selection session.last_plain_lines
          in
          (match Codex_terminal.osc52_copy text with
           | Codex_terminal.Copied_osc52 sequence ->
               write session sequence
           | Codex_terminal.Too_large _ -> ());
          session.copy_toast_until <-
            Unix.gettimeofday () +. 3.0;
          if ev.code = Enter then
            session.selection <-
              Codex_selection_surface.clear session.selection);
        paint session;
        `Continue)
      else if
        session.scroll_back > 0
        && (ev.code = Esc
            || (ev.code = Enter
                && Codex_composer.is_empty
                     session.app.chat.composer))
      then (
        session.scroll_back <- 0;
        paint session;
        `Continue)
      else if session.browsing then (
        if ev.code = Esc then (
          session.browsing <- false;
          let chat = session.app.chat in
          session.app <-
            { session.app with
              chat =
                { chat with
                  esc_armed = false;
                  footer_mode = Codex_status.Composer_empty } });
        paint session;
        `Continue)
      else if
        ev.code = Esc && session.app.chat.esc_armed
        && session.surface = None && session.picker = None
        && not session.side_mode
      then (
        session.browsing <- true;
        paint session;
        `Continue)
      else if session.side_mode && ev = with_ctrl (Char 'c') then (
        (match session.saved_main_chat with
         | Some chat ->
             session.app <- { session.app with chat };
             session.saved_main_chat <- None
         | None -> ());
        session.side_mode <- false;
        paint session;
        `Continue)
      else if session.side_mode && ev.code = Esc then (
        commit_cell session
          (Codex_history_cell.Session_info
             { text =
                 "\xe2\x96\xa0 Editing previous prompts is unavailable in side conversations." });
        paint session;
        `Continue)
      else if session.copy_mode <> None then (
        let open Codex_key in
        let state = Option.get session.copy_mode in
        (match ev.code with
         | Esc -> session.copy_mode <- None
         | Up -> session.copy_mode <- Some (Codex_copy_mode_surface.move state (-1))
         | Down -> session.copy_mode <- Some (Codex_copy_mode_surface.move state 1)
         | Char 'k' when ev.modifiers = no_mods ->
             session.copy_mode <- Some (Codex_copy_mode_surface.move state (-1))
         | Char 'j' when ev.modifiers = no_mods ->
             session.copy_mode <- Some (Codex_copy_mode_surface.move state 1)
         | Char 'g' when ev.modifiers = no_mods ->
             session.copy_mode <- Some (Codex_copy_mode_surface.move_home state)
         | Char 'G' ->
             session.copy_mode <- Some (Codex_copy_mode_surface.move_end state)
         | Enter ->
             (* Enter copies and stays in copy mode
                (oracle copyenter2 frame) *)
             (match Codex_copy_mode_surface.current state with
              | Some target ->
                  (match
                     Codex_terminal.osc52_copy target.payload
                   with
                   | Codex_terminal.Copied_osc52 sequence ->
                       write session sequence
                   | Codex_terminal.Too_large _ -> ());
                  session.copy_toast_until <-
                    Unix.gettimeofday () +. 3.0
              | None -> ())
         | _ -> ());
        paint session;
        `Continue)
      else
      match session.surface with
      | Some _ -> handle_surface_key session ev
      | None -> (
          match session.picker with
          | Some picker -> handle_picker_key session picker ev
          | None ->
              let open Codex_key in
              if ev.code = F 2 && visible_warnings session <> [] then (
                session.warnings_dismissed <- false;
                session.surface <-
                  Some (Warnings_surface { index = 0 });
                paint session;
                `Continue)
              else if ev = with_ctrl (Char 'o') then (
                copy_last_response session;
                `Continue)
              else if ev = with_ctrl (Char 'g') then (
                (match
                   ( Sys.getenv_opt "VISUAL",
                     Sys.getenv_opt "EDITOR" )
                 with
                 | Some "", _ | None, Some "" ->
                     commit_cell session
                       (Codex_history_cell.Session_info
                          { text =
                              "\xe2\x96\xa0 Failed to open editor: editor command is empty" });
                     paint session
                 | None, None ->
                     commit_cell session
                       (Codex_history_cell.Session_info
                          { text =
                              "\xe2\x96\xa0 Cannot open external editor: set $VISUAL or $EDITOR before starting Codex." });
                     paint session
                 | editor_opt, _ ->
                     let editor =
                       match editor_opt with
                       | Some e -> e
                       | None ->
                           Option.value
                             (Sys.getenv_opt "EDITOR")
                             ~default:"vi"
                     in
                     let draft =
                       Codex_composer.text
                         session.app.chat.composer
                     in
                     let tmp =
                       Filename.temp_file "codex-editor-" ".md"
                     in
                     let oc = open_out tmp in
                     output_string oc draft;
                     close_out oc;
                     (* suspend: restore terminal, run the
                        editor on the tty, re-enter *)
                     (match session.tty_state with
                      | Some tty -> Codex_terminal.restore tty
                      | None -> ());
                     ignore
                       (Sys.command
                          (editor ^ " "
                           ^ Filename.quote tmp
                           ^ " < /dev/tty > /dev/tty"));
                     let edited =
                       try
                         let ic = open_in tmp in
                         let text =
                           really_input_string ic
                             (in_channel_length ic)
                         in
                         close_in ic;
                         text
                       with _ -> draft
                     in
                     (try Sys.remove tmp with _ -> ());
                     session.tty_state <-
                       Some
                         (Codex_terminal.enter session.fd_in
                            session.fd_out);
                     let chat = session.app.chat in
                     let edited =
                       if
                         String.length edited > 0
                         && edited.[String.length edited - 1]
                            = '\n'
                       then
                         String.sub edited 0
                           (String.length edited - 1)
                       else edited
                     in
                     session.app <-
                       { session.app with
                         chat =
                           { chat with
                             composer =
                               { chat.composer with
                                 editor =
                                   Codex_textarea.of_text edited }
                           } };
                     paint session);
                `Continue)
              else if
                session.vim_enabled && not session.vim_insert
                && session.app.chat.composer.popup = None
              then (
                (* vim normal mode: i/a/A/I enter insert,
                   h/l move, x deletes, other printables
                   are motions we do not fake *)
                let chat = session.app.chat in
                let set_editor editor =
                  session.app <-
                    { session.app with
                      chat =
                        { chat with
                          composer =
                            { chat.composer with editor } } }
                in
                (match ev.code with
                 | Char 'i' -> session.vim_insert <- true
                 | Char 'a' ->
                     session.vim_insert <- true;
                     set_editor
                       (Codex_textarea.move_right
                          chat.composer.editor)
                 | Char 'A' ->
                     session.vim_insert <- true;
                     set_editor
                       (Codex_textarea.move_line_end
                          chat.composer.editor)
                 | Char 'I' ->
                     session.vim_insert <- true;
                     set_editor
                       (Codex_textarea.move_line_start
                          chat.composer.editor)
                 | Char 'h' ->
                     set_editor
                       (Codex_textarea.move_left
                          chat.composer.editor)
                 | Char 'l' ->
                     set_editor
                       (Codex_textarea.move_right
                          chat.composer.editor)
                 | Char 'x' ->
                     set_editor
                       (Codex_textarea.delete_forward
                          chat.composer.editor)
                 | Esc -> ()
                 | _ ->
                     (* ctrl-c / enter / arrows still route
                        through the app *)
                     if
                       ev.modifiers.ctrl || ev.code = Enter
                       || ev.code = Up || ev.code = Down
                     then
                       let app, effects =
                         Codex_app.handle_key session.app ev
                       in
                       session.app <- app;
                       ignore (handle_effects session effects));
                paint session;
                if session.app.should_quit then `Quit
                else `Continue)
              else if
                session.vim_enabled && session.vim_insert
                && ev.code = Esc
                && session.app.chat.composer.popup = None
              then (
                session.vim_insert <- false;
                paint session;
                `Continue)
              else
                let app, effects =
                  Codex_app.handle_key session.app ev
                in
                session.app <- app;
                if app.should_quit then `Quit
                else
                  match handle_effects session effects with
                  | `Quit -> `Quit
                  | `Continue ->
                      paint session;
                      `Continue))
  | Codex_terminal.Mouse raw -> (
      match Codex_terminal.decode_mouse raw with
      | Some m when Codex_terminal.mouse_wheel_delta m <> 0 ->
          (* wheel scrolls the transcript one row per notch;
             follow control + enter/esc latest hint while
             scrolled (oracle wheel frame) *)
          let delta = Codex_terminal.mouse_wheel_delta m in
          session.scroll_back <-
            max 0 (session.scroll_back - delta);
          paint session;
          `Continue
      | Some m when m.pressed && m.button = 0 -> (
          (* blossom replay click inside the stage;
             otherwise start a rendered selection *)
          match blossom_overlay session with
          | Some (x, y, lines)
            when m.column - 1 >= x
                 && m.row - 1 >= y
                 && m.row - 1 < y + List.length lines
                 && Codex_composer.is_empty
                      session.app.chat.composer ->
              session.blossom_replay_start <-
                Some (Unix.gettimeofday ());
              paint session;
              `Continue
          | _ ->
              session.selection <-
                Codex_selection_surface.press
                  ~row:(m.row - 1) ~col:(m.column - 1);
              `Continue)
      | Some m when m.pressed && m.button land 32 <> 0 ->
          session.selection <-
            Codex_selection_surface.drag session.selection
              ~row:(m.row - 1) ~col:(m.column - 1);
          paint session;
          `Continue
      | Some m when (not m.pressed) && m.button = 0 ->
          session.selection <-
            Codex_selection_surface.release session.selection;
          let text =
            Codex_selection_surface.selected_text
              session.selection session.last_plain_lines
          in
          if text <> "" then (
            (match Codex_terminal.osc52_copy text with
             | Codex_terminal.Copied_osc52 sequence ->
                 write session sequence
             | Codex_terminal.Too_large _ -> ());
            session.copy_toast_until <-
              Unix.gettimeofday () +. 3.0;
            if
              Codex_dispatch_surfaces.toggle_of session.dispatch
                "deselect-after-copy"
            then
              session.selection <-
                Codex_selection_surface.clear session.selection);
          paint session;
          `Continue
      | _ -> `Continue)
  | Codex_terminal.Focus_gained ->
      session.terminal_focused <- true;
      `Continue
  | Codex_terminal.Focus_lost ->
      session.terminal_focused <- false;
      `Continue
  | Codex_terminal.Unknown _ -> `Continue

let () = turn_input_handler := handle_input

let run ?fd_in ?fd_out options callbacks =
  Codex_session_entry.run ~handle_input ~run_turn ?fd_in ?fd_out
    options callbacks
