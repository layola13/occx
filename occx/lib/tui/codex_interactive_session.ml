(* Interactive TUI closed loop: the driver that was
   missing behind differential-scan root R1 (102 true-diff
   entries: the library was transcribed but no binary path
   ever entered raw mode, painted a frame, or read a key).

   Upstream: codex-rs/tui/src/lib.rs run_main /
   app.rs App::run event loop + tui.rs Tui lifecycle.
   This module owns only the terminal session: enter /
   restore (exception-safe), full-screen frame paint
   (Codex_render.screen_of_app), input dispatch through
   Codex_app / Codex_chatwidget / Codex_composer, popup /
   picker / onboarding / approval sub-surfaces, resize
   reflow, title + OSC 7501 program status, OSC 9 notify.

   Everything that needs config / provider / tools /
   app-server is injected by the integrator through
   [callbacks]; this library has no dune dependency on
   the other occx tracks (CONTRACT section 6). The root
   wiring list is in COVERAGE.md (fix round one).

   ococ reuse (copy-style, no dune dep): lib/mini.ml +
   mini_live.ml split scrollback/footer loop shape,
   lib/tui_notty.ml paint/event engine shape,
   lib/tui_input.ml editor keys, lib/permission.ml hybrid
   Once/Always/Reject interaction (approval overlay keys
   and wording stay codex, per the stage-1 decision). *)

(* ---- injected surface ---- *)

type picker_entry = {
  picker_value : string;
  picker_label : string;
  picker_description : string option;
}

type picker_spec = {
  picker_title : string;
  picker_entries : picker_entry list;
  picker_selected : int;
  (* returns the follow-up outcome once the user picks *)
  picker_on_select : string -> slash_outcome;
}

and slash_outcome =
  | Slash_done of string list
    (* notice lines committed to the transcript *)
  | Slash_quit
  | Slash_clear
    (* clear transcript, fresh chat (header repaints) *)
  | Slash_picker of picker_spec
  | Slash_unhandled
    (* fall through to the local notice below *)

(* Turn execution context handed to the integrator's
   run_turn. [emit_delta] streams assistant text into the
   live cell and repaints; [emit_cell] commits a finished
   history cell (exec/patch/notice/...); [request_approval]
   runs the approval overlay sub-loop and returns the
   decision (hybrid Once/Always/Reject mapping is
   Codex_approval_render.hybrid_of_decision);
   [poll_input] must be called periodically by a blocking
   turn runner: it drains pending keys, Esc/Ctrl-C sets
   the interrupt flag read by [interrupted]. *)
type turn_context = {
  emit_delta : string -> unit;
  emit_cell : Codex_history_cell.cell -> unit;
  request_approval :
    Codex_approval.request -> Codex_approval.decision;
  poll_input : unit -> unit;
  interrupted : unit -> bool;
}

type callbacks = {
  run_turn : string -> turn_context -> (unit, string) result;
  run_shell : string -> string * int;
    (* command -> (combined output, exit code) *)
  run_slash :
    Codex_slash.command -> string -> slash_outcome;
}

(* Onboarding gate the integrator asks for when auth /
   trust is missing (config track decides; tui renders).
   The choice callback performs login / trust persistence
   and answers whether the session may continue. *)
type onboarding_choice =
  | Sign_in_chatgpt
  | Sign_in_device_code
  | Provide_api_key
  | Trust_directory
  | Quit_onboarding

type onboarding_spec = {
  onboarding_kind : [ `Sign_in | `Trust of string ];
  onboarding_on_choice :
    onboarding_choice -> [ `Continue | `Quit | `Notice of string ];
}

type options = {
  version : string; (* without leading v *)
  cwd : string;
  cwd_display : string; (* ~-abbreviated, as painted *)
  model_label : string; (* e.g. "gpt-mock default" *)
  session_id : string option;
  initial_prompt : string option;
  onboarding : onboarding_spec option;
  file_candidates : string list;
  skill_candidates : (string * string option) list;
  slash_visible_commands : string list option;
  status_lines : string list;
    (* /status card body supplied by the integrator;
       empty = session builds the minimal card *)
}

let default_options =
  {
    version = "0.0.0";
    cwd = ".";
    cwd_display = ".";
    model_label = "";
    session_id = None;
    initial_prompt = None;
    onboarding = None;
    file_candidates = [];
    skill_candidates = [];
    slash_visible_commands = None;
    status_lines = [];
  }

(* Local slash handling that needs no integrator state.
   Everything else is Slash_unhandled and the caller
   commits an explicit notice: a recognised command must
   never silently do nothing (that was the R1 stub shape
   at command granularity). *)
let local_slash_outcome options (cmd : Codex_slash.command) _args =
  match cmd.command with
  | "quit" | "exit" -> Slash_quit
  | "clear" -> Slash_clear
  | "status" ->
      let lines =
        if options.status_lines <> [] then options.status_lines
        else
          [ "  >_ OpenAI Codex (v" ^ options.version ^ ")";
            "";
            "  Model:               " ^ options.model_label;
            "  Directory:           " ^ options.cwd_display;
            "  Session:             "
            ^ Option.value options.session_id ~default:"<none>" ]
      in
      Slash_done lines
  | "pwd" -> Slash_done [ "  " ^ options.cwd ]
  | _ -> Slash_unhandled

let default_callbacks options =
  {
    run_turn =
      (fun _prompt _ctx ->
        Error "no model provider is wired into this session");
    run_shell =
      (fun _cmd -> ("shell execution is not wired", 1));
    run_slash = local_slash_outcome options;
  }

(* ---- picker / onboarding line builders (pure) ---- *)

let picker_lines ~width spec selected =
  let entries = spec.picker_entries in
  let label_width =
    List.fold_left
      (fun acc e ->
        max acc (Codex_text.display_width e.picker_label))
      0 entries
  in
  let rows =
    entries
    |> List.mapi (fun i e ->
           let marker = if i = selected then "\xe2\x80\xba " else "  " in
           let first =
             Printf.sprintf "%s%d. %s" marker (i + 1)
               (match e.picker_description with
                | Some _ ->
                    Codex_text.pad_to_width e.picker_label
                      (label_width + 2)
                | None -> e.picker_label)
           in
           match e.picker_description with
           | None -> [ first ]
           | Some desc ->
               Codex_text.wrap_text
                 {
                   (Codex_text.wrap_options width) with
                   initial_indent = first;
                   subsequent_indent =
                     String.make (Codex_text.display_width first) ' ';
                 }
                 desc)
    |> List.concat
  in
  [ "  " ^ spec.picker_title; ""; "" ] @ rows
  @ [ ""; "  enter select \xc2\xb7 esc back" ]

let sign_in_lines selected =
  let options =
    [ ("Sign in with ChatGPT",
       "Usage included with Plus, Pro, Business, and Enterprise plans");
      ("Sign in with Device Code",
       "Sign in from another device with a one-time code");
      ("Provide your own API key", "Pay for what you use") ]
  in
  [ "  Welcome to Codex, OpenAI's command-line coding agent";
    "";
    "  Sign in with ChatGPT to use Codex as part of your paid plan";
    "  or connect an API key for usage-based billing";
    "" ]
  @ (options
     |> List.mapi (fun i (label, desc) ->
            [ Printf.sprintf "%s%d. %s"
                (if i = selected then "> " else "  ")
                (i + 1) label;
              "     " ^ desc;
              "" ])
     |> List.concat)
  @ [ "  Press enter to continue" ]

let trust_lines ~path selected =
  [ "  Do you trust the contents of this directory?";
    "";
    "  " ^ path;
    "";
    Printf.sprintf "%s1. Yes, continue"
      (if selected = 0 then "> " else "  ");
    Printf.sprintf "%s2. No, quit"
      (if selected = 1 then "> " else "  ");
    "";
    "  Press enter to continue" ]

(* ---- session loop ---- *)

type session = {
  options : options;
  callbacks : callbacks;
  fd_in : Unix.file_descr;
  fd_out : Unix.file_descr;
  reader : Codex_terminal.reader;
  mutable app : Codex_app.t;
  mutable width : int;
  mutable height : int;
  mutable picker : (picker_spec * int) option;
  mutable interrupt_requested : bool;
  mutable spinner_frame : int;
  mutable last_title : string;
  mutable terminal_focused : bool;
}

let write session s = Codex_terminal.write_all session.fd_out s

let title_base session =
  let cwd = session.options.cwd in
  let base = Filename.basename cwd in
  if base = "" || base = "/" then cwd else base

let spinner_frames =
  [| "\xe2\xa0\x99"; "\xe2\xa0\xb9"; "\xe2\xa0\xb8"; "\xe2\xa0\xbc";
     "\xe2\xa0\xb4"; "\xe2\xa0\xa6"; "\xe2\xa0\xa7"; "\xe2\xa0\x87";
     "\xe2\xa0\x8f"; "\xe2\xa0\x8b" |]
(* braille spinner, oracle title frames ⠙ ⠹ ... *)

let set_title session working =
  let title =
    if working then
      spinner_frames.(session.spinner_frame mod Array.length spinner_frames)
      ^ " " ^ title_base session
    else title_base session
  in
  if title <> session.last_title then (
    session.last_title <- title;
    write session (Codex_terminal.title_sequence title))

let set_program_status session status =
  write session
    (Codex_terminal_title_status.set_program_status_ansi ~id:None
       ~status ~iterm_detail:"" ~emit_iterm_status:false)

let bottom_override session =
  match session.picker with
  | Some (spec, selected) ->
      Some (picker_lines ~width:session.width spec selected)
  | None -> None

let paint session =
  let screen =
    Codex_render.screen_of_app ~width:session.width
      ~height:session.height ~version:session.options.version
      ~cwd_display:session.options.cwd_display
      ~model_label:session.options.model_label
      ?bottom_override:(bottom_override session)
      session.app
  in
  write session (Codex_render.paint_screen screen)

let commit_cell session cell =
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          transcript =
            Codex_history_cell.commit chat.transcript cell } }

let commit_notice session text =
  commit_cell session (Codex_history_cell.Notice { text })

let refresh_size session =
  let width, height = Codex_terminal.terminal_size session.fd_in in
  let app, _effects =
    Codex_app.handle_resize session.app ~width ~height
  in
  session.app <- app;
  session.width <- width;
  session.height <- height

(* Approval sub-loop: enqueue the request, paint the
   overlay, read keys until decided. Program status goes
   blocked:permission while waiting (entry 14). *)
let request_approval session req =
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          approval = Codex_approval.enqueue chat.approval req } };
  set_program_status session
    (Codex_terminal_title_status.Blocked
       Codex_terminal_title_status.Permission);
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
  set_program_status session Codex_terminal_title_status.Working;
  paint session;
  decision

(* Drain pending input during a blocking turn. Esc /
   Ctrl-C request interrupt; other keys are dropped
   (composer is not editable mid-turn in this loop;
   queued-message typing during a turn needs the async
   app-server loop and is registered, not faked). *)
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
        if
          ev = Codex_key.plain Codex_key.Esc
          || ev = Codex_key.with_ctrl (Char 'c')
        then session.interrupt_requested <- true;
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
    poll_input = (fun () -> poll_input session);
    interrupted = (fun () -> session.interrupt_requested);
  }

let rec run_turn session prompt =
  session.interrupt_requested <- false;
  set_program_status session Codex_terminal_title_status.Working;
  set_title session true;
  paint session;
  let started = Unix.gettimeofday () in
  let outcome =
    try session.callbacks.run_turn prompt (turn_context session)
    with exn -> Error (Printexc.to_string exn)
  in
  let elapsed = Unix.gettimeofday () -. started in
  let chat = session.app.chat in
  let chat, effects =
    if session.interrupt_requested then
      Codex_chatwidget.on_turn_interrupted chat
    else Codex_chatwidget.on_turn_complete chat
  in
  session.app <- { session.app with chat };
  (match outcome with
   | Ok () ->
       if not session.interrupt_requested then
         commit_notice session
           (Printf.sprintf "Worked for %s"
              (if elapsed < 1.0 then "<1s"
               else Printf.sprintf "%.0fs" elapsed))
   | Error msg ->
       commit_cell session (Codex_history_cell.Warning { text = msg }));
  set_program_status session Codex_terminal_title_status.Idle;
  set_title session false;
  (* OSC 9 completion notification, unfocused only
     (notifications condition default, entry 22) *)
  if not session.terminal_focused then
    write session
      (Codex_terminal.notify_sequence Codex_terminal.Osc9
         ~title:"Codex" "Turn complete");
  paint session;
  handle_effects session
    (List.map (fun e -> Codex_app.Chat_effect e) effects)

and run_shell session cmd =
  set_program_status session Codex_terminal_title_status.Working;
  let output, code =
    try session.callbacks.run_shell cmd
    with exn -> (Printexc.to_string exn, 1)
  in
  commit_cell session
    (Codex_history_cell.Exec
       { command = cmd;
         output;
         status =
           (if code = 0 then Codex_history_cell.Completed code
            else Codex_history_cell.Failed code) });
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
  | Slash_done lines ->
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
  | Slash_unhandled ->
      commit_notice session
        (Printf.sprintf "/%s is not wired in this build yet"
           cmd.command);
      paint session;
      `Continue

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
                  let outcome =
                    match
                      session.callbacks.run_slash cmd args
                    with
                    | Slash_unhandled ->
                        local_slash_outcome session.options cmd args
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
    session.picker <- Some (spec, min (selected + 1) (count - 1));
    paint session;
    `Continue)
  else if ev.code = Up || ev = plain (Char 'k') then (
    session.picker <- Some (spec, max 0 (selected - 1));
    paint session;
    `Continue)
  else if ev.code = Enter then (
    session.picker <- None;
    match List.nth_opt spec.picker_entries selected with
    | None -> `Continue
    | Some entry ->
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
          (spec.picker_on_select entry.picker_value))
  else `Continue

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
      match session.picker with
      | Some picker -> handle_picker_key session picker ev
      | None ->
          let app, effects = Codex_app.handle_key session.app ev in
          session.app <- app;
          if app.should_quit then `Quit
          else
            match handle_effects session effects with
            | `Quit -> `Quit
            | `Continue ->
                paint session;
                `Continue)
  | Codex_terminal.Mouse raw -> (
      (* wheel scrolls the transcript overlay; clicks are
         registered surface (entry 47) not yet routed *)
      match Codex_terminal.decode_mouse raw with
      | Some m when Codex_terminal.mouse_wheel_delta m <> 0 ->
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

(* Onboarding sub-loop (sign-in / trust). Returns false
   when the user quits before the session starts. *)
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
      { Codex_render.screen_lines =
          Codex_render.pad_to_height session.height
            ("" :: lines);
        screen_cursor_row = 0;
        screen_cursor_col = 0 }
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

(* Entry point for the integrator (bin/main dispatch for
   the bare `codex` / `codex PROMPT` command). Returns the
   process exit code; prints the Session ID line after
   restoring the terminal, matching the oracle Ctrl-C
   exit frame. *)
let run ?(fd_in = Unix.stdin) ?(fd_out = Unix.stdout) options callbacks =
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
          composer =
            { chat.composer with
              file_candidates = options.file_candidates;
              skill_candidates = options.skill_candidates;
              slash_visible = options.slash_visible_commands } } }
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
      interrupt_requested = false;
      spinner_frame = 0;
      last_title = "";
      terminal_focused = true }
  in
  Codex_terminal.install_resize_handler ();
  let tty = Codex_terminal.enter fd_in fd_out in
  let exit_code = ref 0 in
  let restored = ref false in
  let restore_once () =
    if not !restored then (
      restored := true;
      Codex_terminal.restore tty)
  in
  (try
     set_title session false;
     set_program_status session Codex_terminal_title_status.Idle;
     let proceed =
       match options.onboarding with
       | None -> true
       | Some spec -> run_onboarding session spec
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
                   { chat with
                     turn = Codex_chatwidget.Running;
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
                 ~timeout_ms:250
             with
             | None -> loop `Continue
             | Some event -> loop (handle_input session event))
       in
       loop initial)
   with exn ->
     (* panic restore path (entry 46): restore the terminal
        before reporting, then exit nonzero *)
     exit_code := 1;
     restore_once ();
     Printf.eprintf "codex tui: %s\n" (Printexc.to_string exn));
  restore_once ();
  (match options.session_id with
   | Some id ->
       Codex_terminal.write_all fd_out ("Session ID: " ^ id ^ "\n")
   | None -> ());
  !exit_code
