(* Session entry point (split from
   codex_interactive_session for the line cap):
   onboarding sub-loop, supply-fallback option
   derivation, session construction, main event loop,
   panic restore + Session ID exit line. Input and
   turn execution are injected by the session loop. *)

open Codex_session_state

(* Onboarding sub-loop; false = quit before start. *)
let run_onboarding session spec =
  let count =
    match spec.onboarding_kind with `Sign_in -> 3 | `Trust _ -> 2
  in
  let selected = ref 0 in
  let rec loop () =
    let lines =
      match spec.onboarding_kind with
      | `Sign_in -> sign_in_lines !selected
      | `Trust path -> trust_lines ~path !selected
    in
    let screen =
      Codex_render.screen_of_styled ~height:session.height
        ~cursor_row:0 ~cursor_col:0
        (Codex_render.style_onboarding_lines lines)
    in
    write session (Codex_render.paint_screen screen);
    match
      Codex_terminal.read_event_timeout session.reader ~timeout_ms:250
    with
    | None -> loop ()
    | Some Codex_terminal.Resize ->
        refresh_size session;
        loop ()
    | Some (Codex_terminal.Key ev) ->
        let open Codex_key in
        if ev.code = Down || ev = plain (Char 'j') then (
          selected := min (!selected + 1) (count - 1);
          loop ())
        else if ev.code = Up || ev = plain (Char 'k') then (
          selected := max 0 (!selected - 1);
          loop ())
        else if
          ev.code = Esc || ev = plain (Char 'q')
          || ev = with_ctrl (Char 'c')
          || ev = with_ctrl (Char 'd')
        then false
        else if ev.code = Enter then
          let choice =
            match (spec.onboarding_kind, !selected) with
            | `Sign_in, 0 -> Sign_in_chatgpt
            | `Sign_in, 1 -> Sign_in_device_code
            | `Sign_in, _ -> Provide_api_key
            | `Trust _, 0 -> Trust_directory
            | `Trust _, _ -> Quit_onboarding
          in
          (match spec.onboarding_on_choice choice with
           | `Continue -> true
           | `Quit -> false
           | `Notice _ -> loop ())
        else loop ()
    | Some _ -> loop ()
  in
  loop ()

(* Update prompt sub-loop (entry 31): shown before
   onboarding unless an initial prompt was given.
   Returns `Continue, or `Run_update action when the
   user picks Update now (terminal restored by caller,
   command run after exit like upstream AppExitInfo). *)
let run_update_prompt session =
  let open Codex_update_prompt_surface in
  let codex_home = Codex_session_supply.codex_home () in
  let check =
    Codex_session_supply.config_bool "" "check_for_update_on_startup"
    <> Some false
  in
  match
    ( upgrade_version_for_popup ~codex_home
        ~current_version:session.options.version
        ~check_on_startup:check,
      update_action_of_env () )
  with
  | Some latest, Some action ->
      let highlighted = ref Update_now in
      let rec loop () =
        let lines =
          lines ~current_version:session.options.version
            ~latest_version:latest ~action ~highlighted:!highlighted
        in
        let styled =
          List.mapi
            (fun i line ->
              let style =
                if i = 1 then Codex_style.bold Codex_style.default_style
                else if i = 2 || i = 8 then
                  Codex_style.dim Codex_style.default_style
                else Codex_style.default_style
              in
              Codex_render.pair_of_spans
                [ Codex_style.span ~style line ])
            lines
        in
        let screen =
          Codex_render.screen_of_styled ~height:session.height
            ~cursor_row:0 ~cursor_col:0 styled
        in
        write session (Codex_render.paint_screen screen);
        match
          Codex_terminal.read_event_timeout session.reader
            ~timeout_ms:250
        with
        | None -> loop ()
        | Some Codex_terminal.Resize ->
            refresh_size session;
            loop ()
        | Some (Codex_terminal.Key ev) ->
            let open Codex_key in
            let select sel =
              match sel with
              | Update_now -> `Run_update action
              | Not_now -> `Continue
              | Dont_remind ->
                  dismiss_version codex_home latest;
                  `Continue
            in
            if
              ev = with_ctrl (Char 'c') || ev = with_ctrl (Char 'd')
              || ev.code = Esc
            then select Not_now
            else if ev.code = Down || ev = plain (Char 'j') then (
              highlighted := next_selection !highlighted;
              loop ())
            else if ev.code = Up || ev = plain (Char 'k') then (
              highlighted := prev_selection !highlighted;
              loop ())
            else if ev = plain (Char '1') then select Update_now
            else if ev = plain (Char '2') then select Not_now
            else if ev = plain (Char '3') then select Dont_remind
            else if ev.code = Enter then select !highlighted
            else loop ()
        | Some _ -> loop ()
      in
      loop ()
  | _ -> `Continue

(* Entry point for bin/main; returns exit code and prints
   the Session ID line after restoring the terminal. *)

let scan_file_candidates cwd =
  let rec walk depth prefix dir acc =
    if depth < 0 || List.length acc >= 500 then acc
    else
      match Sys.readdir dir with
      | exception _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              if name = ".git" || List.length acc >= 500 then acc
              else
                let rel =
                  if prefix = "" then name else prefix ^ "/" ^ name
                in
                let full = Filename.concat dir name in
                if Sys.is_directory full then
                  walk (depth - 1) rel full (rel :: acc)
                else rel :: acc)
            acc names
  in
  List.sort compare (walk 2 "" cwd [])

let run ~handle_input ~run_turn ?(fd_in = Unix.stdin)
    ?(fd_out = Unix.stdout) options callbacks =
  let options =
    { options with
      cwd_display = abbrev_home options.cwd_display;
      model_label =
        (if options.model_label = ""
            || String.contains options.model_label ' '
         then options.model_label
         else options.model_label ^ " default");
      file_candidates =
        (if options.file_candidates = [] then
           scan_file_candidates options.cwd
         else options.file_candidates);
      (* supply fallback: integrator values win, empty
         options derive from CODEX_HOME like upstream *)
      warnings =
        (if options.warnings = [] then
           Codex_session_supply.startup_warnings ()
         else options.warnings);
      resume_sessions =
        (if options.resume_sessions = [] then
           Codex_session_supply.resume_entries ~cwd:options.cwd
         else options.resume_sessions);
      current_theme =
        (match options.current_theme with
         | Some _ -> options.current_theme
         | None -> Codex_session_supply.current_theme ());
      skill_candidates =
        (if options.skill_candidates = [] then
           Codex_session_supply.skill_candidates ()
         else options.skill_candidates);
      slash_visible_commands =
        Option.map
          (List.filter (fun name ->
               not
                 (List.mem name
                    Codex_dispatch_surfaces.gated_unrecognized)
               && name <> "daybreak"))
          options.slash_visible_commands;
      first_run =
        options.first_run
        || (options.onboarding = None
            && Codex_session_supply.first_run ()) }
  in
  (match (Sys.getenv_opt "CODEX_HOME", options.session_id) with
   | Some home, Some id ->
       Codex_markdown.set_visualization_context ~codex_home:home
         ~session_id:id
   | _ -> ());
  (* keymap/statusline/title config readback (closing
     line D): persisted setup values take effect at
     startup; an invalid keymap config keeps defaults
     and surfaces a notice below, never a silent
     winner. *)
  let keymap_config_error =
    match
      Codex_keymap_statusline_config_wiring.load_from_config ()
    with
    | Ok () -> None
    | Error message -> Some message
  in
  let width, height = Codex_terminal.terminal_size fd_in in
  let app = Codex_app.create ~width ~height in
  let chat = app.chat in
  let app =
    { app with
      chat =
        { chat with
          model =
            (if options.model_label = "" then None
             else Some options.model_label);
          thread_id = options.session_id;
          status_line_items =
            Codex_keymap_statusline_config_wiring
            .configured_status_line_items ();
          composer =
            { chat.composer with
              file_candidates = options.file_candidates;
              skill_candidates = options.skill_candidates;
              slash_visible = options.slash_visible_commands } } }
  in
  (* setup pickers open on the configured items, not
     hard-coded defaults (closing line D readback) *)
  let picker_items configured catalog_ids =
    List.map (fun id -> (id, true)) configured
    @ List.filter_map
        (fun id ->
          if List.mem id configured then None
          else Some (id, false))
        catalog_ids
  in
  let dispatch_title_items =
    picker_items
      (Option.value
         (Codex_keymap_statusline_config_wiring
          .configured_title_items ())
         ~default:
           Codex_keymap_statusline_config_wiring
           .default_title_items)
      (List.map fst Codex_dispatch_surfaces.title_catalog)
  in
  let dispatch_statusline_items =
    picker_items
      (Codex_keymap_statusline_config_wiring
       .configured_status_line_items ())
      (List.map
         (fun (item : Codex_status_items.item) -> item.id)
         Codex_status_items.all)
  in
  let session =
    { options;
      callbacks;
      fd_in;
      fd_out;
      reader = Codex_terminal.create_reader fd_in;
      app;
      width;
      height;
      picker = None;
      picker_back = [];
      permission_override = None;
      interrupt_requested = false;
      spinner_frame = 0;
      last_title = "";
      terminal_focused = true;
      vim_enabled = false;
      vim_insert = false;
      surface = None;
      warnings = options.warnings;
      warnings_dismissed = false;
      dismissed_warnings = [];
      model_warning_added = false;
      selection = Codex_selection_surface.empty;
      last_plain_lines = [];
      last_painted_lines = [];
      last_painted_cursor = (-1, -1);
      goal = None;
      exit_arm_until = 0.0;
      elicitation_active = false;
      pending_review = None;
      browsing = false;
      browsing_origin_detailed = false;
      side_mode = false;
      saved_main_chat = None;
      saved_warnings = [];
      suppress_interrupt_cell = false;
      copy_toast_until = 0.0;
      current_theme =
        Option.value options.current_theme
          ~default:"catppuccin-mocha";
      blossom_eligible = options.initial_prompt = None;
      blossom_replay_start = None;
      dispatch =
        { Codex_dispatch_surfaces.default_state with
          toggles =
            Codex_session_supply.dispatch_toggles
              ~cwd:options.cwd ();
          title_items = dispatch_title_items;
          statusline_items = dispatch_statusline_items;
          current_theme =
            Option.value options.current_theme
              ~default:"Automatic" };
      test_notification_at = None;
      turn_started = None;
      queued_messages = [];
      model_override = None;
      cwd_override = None;
      return_to_config = false;
      exit_label = "Session ID";
      copy_mode = None;
      scroll_back = 0;
      approval_active = false;
      tty_state = None;
      resume_rows = options.resume_sessions;
      last_turn_text = "";
      turn_tips = Codex_tooltip_pool.empty_turn_tips;
      turn_tip_text = None;
      leader_pending = false;
      last_composer_activity_ms = None;
      paint_lock = Mutex.create () }
  in
  List.iter
    (fun entry ->
      commit_cell session
        (Codex_history_cell.Warning
           { text = entry.Codex_picker_surfaces.warning_text }))
    options.warnings;
  (match keymap_config_error with
   | Some message ->
       commit_cell session
         (Codex_history_cell.Warning { text = message })
   | None -> ());
  (* resumed/forked startup: replay the rollout transcript
     into the waterfall (upstream chatwidget_init_for_
     forked_or_resumed_thread); model input alone left a
     blank history that looked like lost sessions *)
  (match options.initial_resume_id with
   | Some id ->
       let replay = Codex_session_supply.resume_replay id in
       session.dispatch <-
         { session.dispatch with
           plan_mode = replay.replay_plan_mode };
       (match replay.replay_model_label with
        | Some label -> session.model_override <- Some label
        | None -> ());
       List.iter (commit_cell session) replay.replay_cells
   | None -> ());
  if options.first_run then
    commit_cell session
      (Codex_history_cell.Session_info
         { text =
             "  To get started, describe a task or try one of these commands:\n\n  /init - create an AGENTS.md file with instructions for Codex\n  /status - show current session configuration\n  /permissions - choose what Codex is allowed to do\n  /model - choose what model and reasoning effort to use\n  /review - review any changes and find issues" });
  (match options.tooltip with
   | Some tip ->
       commit_cell session
         (Codex_history_cell.Session_info
            { text = "  Tip: " ^ tip })
   | None -> ());
  Random.self_init ();
  Codex_terminal.install_resize_handler ();
  let tty = Codex_terminal.enter fd_in fd_out in
  session.tty_state <- Some tty;
  let exit_code = ref 0 in
  let pending_update = ref None in
  let restored = ref false in
  let restore_once () =
    if not !restored then (
      restored := true;
      match session.tty_state with
      | Some tty -> Codex_terminal.restore tty
      | None -> Codex_terminal.restore tty)
  in
  (try
     set_title session false;
     set_program_status session Codex_terminal_title_status.Idle;
     let update_outcome =
       match options.initial_prompt with
       | Some prompt when prompt <> "" -> `Continue
       | _ -> run_update_prompt session
     in
     let proceed =
       match update_outcome with
       | `Run_update action ->
           pending_update := Some action;
           false
       | `Continue -> (
           match options.onboarding with
           | None -> true
           | Some spec -> run_onboarding session spec)
     in
     if proceed then (
       paint session;
       let initial =
         match options.initial_prompt with
         | None -> `Continue
         | Some prompt ->
             let chat = session.app.chat in
             session.app <-
               { session.app with
                 chat =
                   Codex_chatwidget.begin_turn
                     { chat with
                       transcript =
                       Codex_history_cell.commit chat.transcript
                         (Codex_history_cell.User
                            { message = prompt; image_count = 0 }) } };
             run_turn session prompt
       in
       let rec loop state =
         match state with
         | `Quit -> ()
         | `Continue -> (
             match
               Codex_terminal.read_event_timeout session.reader
                 ~timeout_ms:
                   (* blossom replay frames at the upstream
                      50ms FRAME_INTERVAL; idle poll 250ms *)
                   (if session.blossom_replay_start <> None then
                      Codex_blossom_render.frame_interval_ms
                    else 250)
             with
             | None ->
                 (match session.test_notification_at with
                  | Some at when Unix.gettimeofday () >= at ->
                      session.test_notification_at <- None;
                      session.dispatch <-
                        { session.dispatch with
                          config_notice =
                            Some
                              "Test sent \xc2\xb7 check terminal/system settings" };
                      notify_user ~force:true session
                        "Test notification";
                      paint session
                  | _ -> ());
                 (if
                    session.copy_toast_until > 0.0
                    && Unix.gettimeofday ()
                       >= session.copy_toast_until
                  then (
                    session.copy_toast_until <- 0.0;
                    paint session));
                 (match session.blossom_replay_start with
                  | Some started
                    when Codex_blossom_render.replay_active
                           (Unix.gettimeofday () -. started) ->
                      paint session
                  | Some _ ->
                      session.blossom_replay_start <- None;
                      paint session
                  | None -> ());
                 loop `Continue
             | Some event -> loop (handle_input session event))
       in
       loop initial)
   with exn ->
     (* panic restore path (entry 46): restore the terminal
        before reporting, then exit nonzero *)
     exit_code := 1;
     restore_once ();
     Printf.eprintf "codex tui: %s\n%s" (Printexc.to_string exn)
       (Printexc.get_backtrace ()));
  restore_once ();
  (match !pending_update with
   | Some action ->
       exit_code :=
         (match
            Unix.system
              (Codex_update_prompt_surface.command_str action)
          with
          | Unix.WEXITED code -> code
          | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> 1)
   | None -> (
       match options.session_id with
       | Some id ->
           Codex_terminal.write_all fd_out
             (session.exit_label ^ ": " ^ id ^ "\n")
       | None -> ()));
  !exit_code

