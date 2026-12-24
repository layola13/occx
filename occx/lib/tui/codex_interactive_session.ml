(* Interactive TUI closed loop (root R1 driver): raw-mode
   enter/restore, full-frame paint, input dispatch, popup /
   picker / onboarding / approval / dispatch panels.
   Provider/tools/config injected via callbacks. ococ
   copy-style reuse: mini loop, tui_notty, tui_input. *)

type picker_entry = Codex_local_dispatch.picker_entry = {
  picker_value : string;
  picker_label : string;
  picker_description : string option;
}

type picker_spec = Codex_local_dispatch.picker_spec = {
  picker_title : string;
  picker_entries : picker_entry list;
  picker_selected : int;
  picker_numbered : bool;
  picker_hint : string;
  picker_footer_blank : bool;
  picker_on_select : string -> slash_outcome;
}

and slash_outcome = Codex_local_dispatch.slash_outcome =
  | Slash_done of string list
  | Slash_notice of string list
  | Slash_quit
  | Slash_clear
  | Slash_picker of picker_spec
  | Slash_skills_list
  | Slash_skills_toggle
  | Slash_unhandled

(* Turn context for the integrator's run_turn: emit_delta
   streams, emit_cell commits, request_approval runs the
   overlay, poll_input drains keys (Esc/Ctrl-C interrupt). *)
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

(* Onboarding gate (auth/trust); choice callback persists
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
    (* /status card body; empty = minimal card *)
  warnings : string list;
    (* retained startup warnings; integrator supply *)
  resume_sessions : Codex_picker_surfaces.resume_entry list;
    (* /resume rows; selection via run_slash "resume" *)
  current_theme : string option;
    (* current theme; selection via run_slash "theme" *)
  first_run : bool;
    (* first-run getting-started guidance cell *)
  tooltip : string option;
    (* startup tooltip text supplied by the integrator *)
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
    warnings = [];
    resume_sessions = [];
    current_theme = None;
    first_run = false;
    tooltip = None;
  }

(* Local slash handling (dispatch module); unhandled
   commands commit an explicit notice, never silence. *)
let local_slash_outcome (options : options) cmd args =
  Codex_local_dispatch.local_slash_outcome
    { Codex_local_dispatch.version = options.version;
      cwd = options.cwd;
      cwd_display = options.cwd_display;
      model_label = options.model_label;
      session_id = options.session_id;
      status_lines = options.status_lines;
      skill_candidates = options.skill_candidates }
    cmd args
let default_callbacks options =
  {
    run_turn =
      (fun _prompt _ctx ->
        Error "no model provider is wired into this session");
    run_shell =
      (fun _cmd -> ("shell execution is not wired", 1));
    run_slash = local_slash_outcome options;
  }
let picker_lines = Codex_local_dispatch.picker_lines
let sign_in_lines = Codex_local_dispatch.sign_in_lines
let trust_lines = Codex_local_dispatch.trust_lines

(* Dedicated surfaces: theme/warnings/panels replace the
   bottom block; keymap/resume paint full-screen. *)
type surface =
  | Theme_surface of {
      filter : string;
      selected : int;
      start : int;
    }
  | Keymap_surface of {
      tab : int;
      filter : string;
      selected : int;
    }
  | Keymap_menu of {
      row : Codex_keymap_catalog.action_row;
      selected : int;
      tab : int;
      filter : string;
      list_selected : int;
    }
  | Keymap_capture of {
      row : Codex_keymap_catalog.action_row;
      tab : int;
      filter : string;
      list_selected : int;
    }
  | Resume_surface of { filter : string; selected : int }
  | Warnings_surface of { index : int }
  | Panel_surface of Codex_dispatch_surfaces.panel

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
  mutable vim_enabled : bool;
  mutable vim_insert : bool;
  mutable surface : surface option;
  mutable warnings : string list;
  mutable warnings_dismissed : bool;
  mutable current_theme : string;
  mutable blossom_eligible : bool;
  mutable blossom_replay_start : float option;
  mutable dispatch : Codex_dispatch_surfaces.state;
  mutable test_notification_at : float option;
  mutable turn_started : float option;
  mutable queued_messages : string list;
  mutable model_override : string option;
  mutable cwd_override : string option;
  mutable return_to_config : bool;
  mutable exit_label : string;
  mutable copy_mode : bool;
  mutable approval_active : bool;
  mutable tty_state : Codex_terminal.tty option;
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
  match session.surface with
  | Some (Theme_surface { filter; selected; start }) ->
      Some
        (Codex_picker_surfaces.theme_lines ~start ~filter
           ~selected ~current:session.current_theme ())
  | Some (Warnings_surface { index }) ->
      Some
        (if session.warnings = [] then
           [ "  Warnings"; ""; "  No warnings"; ""; ""; "";
             ""; ""; ""; ""; "";
             "  k keep & next \xc2\xb7 esc dismiss & close \xc2\xb7 ^o copy \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 warning \xc2\xb7 \xe2\x86\x93 scroll" ]
         else
           Codex_picker_surfaces.warnings_lines
             ~width:session.width ~warnings:session.warnings
             ~index)
  | Some (Panel_surface panel)
    when not (Codex_dispatch_surfaces.is_above panel) ->
      Some
        (Codex_dispatch_surfaces.lines session.dispatch
           ~width:session.width
           ~model_label:session.options.model_label
           ~cwd_display:session.options.cwd_display
           ~session_id:session.options.session_id panel)
  | Some (Keymap_menu { row; selected; _ }) ->
      let items =
        if row.bindings = "unbound" then
          [ ("Set key", "Capture a key for this unbound action") ]
        else
          [ ( "Replace binding",
              "Capture a replacement key for `" ^ row.bindings
              ^ "`" );
            ( "Add alternate binding",
              "Keep `" ^ row.bindings ^ "` and add another key" ) ]
      in
      let items =
        items
        @ [ ("Use leader...", "Bind a leader chord for this action");
            ( "Remove custom binding",
              "No custom root override to remove" ) ]
      in
      Some
        (picker_lines ~width:session.width
           { picker_title =
               "Edit Shortcut\n  " ^ row.label ^ " \xc2\xb7 "
               ^ row.context_label ^ "\n  Current "
               ^ row.bindings
               ^ " \xc2\xb7 Default keymap\n  Config `tui.keymap."
               ^ row.context ^ "." ^ row.action ^ "`\n  "
               ^ row.description;
             picker_entries =
               List.map
                 (fun (label, desc) ->
                   { picker_value = label;
                     picker_label = label;
                     picker_description = Some desc })
                 items;
             picker_selected = selected;
             picker_numbered = false;
             picker_hint = "enter select \xc2\xb7 esc back";
             picker_footer_blank = false;
             picker_on_select = (fun _ -> Slash_unhandled) }
           selected)
  | Some (Keymap_capture { row; _ }) ->
      Some
        [ ""; "  Edit Shortcut";
          "  " ^ row.label ^ " \xc2\xb7 " ^ row.context_label;
          ""; "  Press a key to bind (esc cancel)"; "";
          "  enter select \xc2\xb7 esc back" ]
  | _ -> (
      match session.picker with
      | Some (spec, selected) ->
          Some (picker_lines ~width:session.width spec selected)
      | None -> None)
let warning_label session =
  if session.warnings = [] || session.warnings_dismissed then
    None
  else
    Some
      (Printf.sprintf "\xe2\x9a\xa0 %d warning%s \xc2\xb7 f2 to view"
         (List.length session.warnings)
         (if List.length session.warnings = 1 then "" else "s"))

(* Blossom overlay: settled pose above the composer on
   the startup transcript; replay phase after a click. *)
let blossom_overlay session =
  if
    (not session.blossom_eligible)
    || session.surface <> None || session.picker <> None
    || session.app.overlay <> Codex_app.No_overlay
    || Codex_chatwidget.is_task_running session.app.chat
    || session.app.chat.composer.popup <> None
  then None
  else
    let available_bottom = session.height - 4 in
    match
      Codex_blossom_render.stage
        ~screen_width:session.width
        ~screen_height:session.height ~available_bottom
    with
    | None -> None
    | Some (x, y, w, h) ->
        let phase =
          match session.blossom_replay_start with
          | None -> Codex_blossom_render.settled_phase
          | Some started ->
              let elapsed = Unix.gettimeofday () -. started in
              (3.6 +. elapsed)
              /. Codex_blossom_render.loop_seconds
        in
        Some
          ( x,
            y,
            Codex_blossom_render.stage_lines ~columns:w ~rows:h
              ~phase )
let paint session =
  match session.surface with
  | Some (Keymap_surface { tab; filter; selected }) ->
      let lines =
        Codex_picker_surfaces.keymap_lines ~width:session.width
          ~height:session.height ~tab ~filter ~selected
      in
      write session
        (Codex_render.paint_screen
           (Codex_render.screen_of_styled
              ~height:session.height ~cursor_row:0 ~cursor_col:0
              (Codex_render.style_override_lines lines)))
  | Some (Resume_surface { filter; selected }) ->
      let lines =
        Codex_picker_surfaces.resume_lines ~width:session.width
          ~height:session.height ~filter ~selected
          session.options.resume_sessions
      in
      write session
        (Codex_render.paint_screen
           (Codex_render.screen_of_styled
              ~height:session.height ~cursor_row:0 ~cursor_col:0
              (Codex_render.style_override_lines lines)))
  | _ ->
      let above_composer, hint_blank =
        match session.surface with
        | Some (Panel_surface panel)
          when Codex_dispatch_surfaces.is_above panel ->
            ( Codex_dispatch_surfaces.lines session.dispatch
                ~width:session.width
                ~model_label:session.options.model_label
                ~cwd_display:session.options.cwd_display
                ~session_id:session.options.session_id panel
              @ List.init
                  (Codex_dispatch_surfaces.above_gap panel)
                  (fun _ -> ""),
              panel.kind = Codex_dispatch_surfaces.Presets )
        | _ ->
            (match session.turn_started with
             | None -> ([], false)
             | Some started ->
                 let elapsed =
                   int_of_float (Unix.gettimeofday () -. started)
                 in
                 let glyph =
                   if session.spinner_frame mod 2 = 0 then
                     "\xe2\x97\xa6"
                   else "\xe2\x80\xa2"
                 in
                 let working =
                   Printf.sprintf
                     "%s Working (%ds \xe2\x80\xa2 esc to interrupt)"
                     glyph elapsed
                 in
                 let queued =
                   match session.queued_messages with
                   | [] -> []
                   | msgs ->
                       "" :: "\xe2\x80\xa2 Queued follow-up inputs"
                       :: List.map
                            (fun m -> "  \xe2\x86\xb3 " ^ m) msgs
                       @ [ "    shift+\xe2\x86\x90 edit last queued message" ]
                 in
                 (working :: queued @ [ ""; "" ], false))
      in
      let model_label =
        if session.dispatch.plan_mode then
          let m =
            Option.value session.model_override
              ~default:session.options.model_label
          in
          if String.length m > 8
             && String.sub m (String.length m - 8) 8 = " default"
          then String.sub m 0 (String.length m - 8) ^ " medium"
          else m
        else
          Option.value session.model_override
            ~default:session.options.model_label
      in
      let cwd_display =
        Option.value session.cwd_override
          ~default:session.options.cwd_display
      in
      let screen =
        Codex_render.screen_of_app ~width:session.width
          ~height:session.height
          ~version:session.options.version
          ~cwd_display
          ~model_label
          ~vim_label:
            (if session.dispatch.plan_mode then "Plan mode"
             else if session.vim_enabled then
               if session.vim_insert then "Vim: Insert"
               else "Vim: Normal"
             else "")
          ?bottom_override:(bottom_override session)
          ?warning_label:(warning_label session)
          ~hide_warnings:true ?blossom:(blossom_overlay session)
          ~above_composer ~hint_blank
          ~footer_override:
            (if session.copy_mode then
               [ "  Copy whole response";
                 "  \xe2\x86\x91/\xe2\x86\x93/j/k select \xc2\xb7 g/G ends \xc2\xb7 enter copy \xc2\xb7 esc close" ]
             else [])
          session.app
      in
      write session (Codex_render.paint_screen screen)
let commit_cell session cell =
  (* non-startup content dismisses the blossom *)
  (match cell with
   | Codex_history_cell.Warning _
   | Codex_history_cell.Session_info _ -> ()
   | _ -> session.blossom_eligible <- false);
  let chat = session.app.chat in
  session.app <-
    { session.app with
      chat =
        { chat with
          transcript =
            Codex_history_cell.commit chat.transcript cell } }
let commit_notice session text =
  commit_cell session (Codex_history_cell.Notice { text })

(* oracle separator: "  Worked for <1s \xe2\x80\xa2 7:03 PM" *)
let worked_line elapsed =
  let tm = Unix.localtime (Unix.gettimeofday ()) in
  let hour12 = let h = tm.Unix.tm_hour mod 12 in if h = 0 then 12 else h in
  Printf.sprintf "  Worked for %s \xe2\x80\xa2 %d:%02d %s"
    (if elapsed < 1.0 then "<1s" else Printf.sprintf "%.0fs" elapsed)
    hour12 tm.Unix.tm_min
    (if tm.Unix.tm_hour < 12 then "AM" else "PM")
let commit_worked session elapsed =
  commit_cell session
    (Codex_history_cell.Session_info { text = worked_line elapsed })
let refresh_size session =
  let width, height = Codex_terminal.terminal_size session.fd_in in
  let app, _effects =
    Codex_app.handle_resize session.app ~width ~height
  in
  session.app <- app;
  session.width <- width;
  session.height <- height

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
let abbrev_home path =
  match Sys.getenv_opt "HOME" with
  | Some home
    when path = home
         || (String.length path > String.length home
             && String.sub path 0 (String.length home + 1)
                = home ^ "/") ->
      "~" ^ String.sub path (String.length home)
              (String.length path - String.length home)
  | _ -> path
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

(* Drain input during a blocking turn: Esc/Ctrl-C
   interrupt, typing edits the queued-message draft,
   Tab/Enter queues it for drain after the turn. *)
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
        if ev = plain Esc || ev = with_ctrl (Char 'c') then
          session.interrupt_requested <- true
        else if ev.code = Tab || ev.code = Enter then (
          let draft =
            String.trim
              (Codex_composer.text session.app.chat.composer)
          in
          if draft <> "" then (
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
    set_composer_text session ("/ " ^ cmd.command);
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
            session.copy_mode <- true;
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
  session.interrupt_requested <- false;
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
      if not session.approval_active then (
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
    if session.interrupt_requested then
      Codex_chatwidget.on_turn_interrupted chat
    else Codex_chatwidget.on_turn_complete chat
  in
  session.app <- { session.app with chat };
  (match outcome with
   | Ok () ->
       if not session.interrupt_requested then
         commit_worked session elapsed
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
                            session.surface <-
                              Some
                                (Resume_surface
                                   { filter = ""; selected = 0 });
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
                  set_composer_text session ("/ " ^ name);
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
    session.picker <- Some (spec, min (selected + 1) (count - 1));
    paint session;
    `Continue)
  else if ev.code = Up || ev = plain (Char 'k') then (
    session.picker <- Some (spec, max 0 (selected - 1));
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
        let selected = min (selected + 1) (max 0 (count - 1)) in
        let start =
          if selected >= start + 8 then selected - 7 else start
        in
        session.surface <-
          Some (Theme_surface { filter; selected; start });
        repaint ())
      else if ev.code = Up then (
        let selected = max 0 (selected - 1) in
        let start = if selected < start then selected else start in
        session.surface <-
          Some (Theme_surface { filter; selected; start });
        repaint ())
      else if ev.code = Enter then (
        (match List.nth_opt names selected with
         | Some name ->
             session.current_theme <- name;
             (* persistence is integrator supply *)
             ignore
               (session.callbacks.run_slash
                  (synthetic_command "theme") name)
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
             commit_notice session
               (Printf.sprintf
                  "Shortcut for %s set to `%s` (config persistence is integrator supply)."
                  row.label spec));
        repaint ()
  | Some (Resume_surface { filter; selected }) ->
      let rows =
        List.filter
          (fun e ->
            (not e.Codex_picker_surfaces.resume_archived)
            && Codex_picker_surfaces.contains_ci
                 e.resume_title filter)
          session.options.resume_sessions
      in
      let count = List.length rows in
      if ev.code = Esc || ev = with_ctrl (Char 'c') then (
        session.surface <- None;
        repaint ())
      else if ev.code = Down then (
        session.surface <-
          Some
            (Resume_surface
               { filter;
                 selected = min (selected + 1) (max 0 (count - 1)) });
        repaint ())
      else if ev.code = Up then (
        session.surface <-
          Some
            (Resume_surface
               { filter; selected = max 0 (selected - 1) });
        repaint ())
      else if ev.code = Enter then (
        session.surface <- None;
        (match List.nth_opt rows selected with
         | Some entry -> (
             match
               session.callbacks.run_slash
                 (synthetic_command "resume") entry.resume_id
             with
             | Slash_unhandled ->
                 commit_notice session
                   ("/resume is not wired in this build yet (session supply registered)")
             | outcome ->
                 ignore
                   (apply_slash_outcome session
                      (synthetic_command "resume") outcome))
         | None -> ());
        repaint ())
      else if ev.code = Backspace then (
        session.surface <-
          Some
            (Resume_surface
               { filter = filter_backspace filter; selected = 0 });
        repaint ())
      else
        (match ev.code with
         | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
             session.surface <-
               Some
                 (Resume_surface
                    { filter = filter ^ String.make 1 c;
                      selected = 0 });
             repaint ()
         | _ -> `Continue)
  | Some (Panel_surface panel) ->
      let state, panel', action =
        Codex_dispatch_surfaces.handle_key session.dispatch
          panel ev
      in
      session.dispatch <- state;
      session.surface <-
        Option.map (fun p -> Panel_surface p) panel';
      apply_panel_action session action
  | Some (Warnings_surface { index }) ->
      let count = List.length session.warnings in
      if ev.code = Esc then (
        session.warnings_dismissed <- true;
        session.surface <- None;
        repaint ())
      else if ev = plain (Char 'k') then (
        if index + 1 >= count then (
          session.warnings_dismissed <- true;
          session.surface <- None)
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
      if session.copy_mode then (
        let open Codex_key in
        if ev.code = Esc then session.copy_mode <- false
        else if ev.code = Enter then (
          session.copy_mode <- false;
          copy_last_response session);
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
              if ev.code = F 2 && session.warnings <> [] then (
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
      (* wheel scrolls the transcript overlay; clicks are
         registered surface (entry 47) not yet routed *)
      match Codex_terminal.decode_mouse raw with
      | Some m when Codex_terminal.mouse_wheel_delta m <> 0 ->
          paint session;
          `Continue
      | Some m when m.pressed && m.button = 0 -> (
          (* blossom replay click inside the stage *)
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
          | _ -> `Continue)
      | _ -> `Continue)
  | Codex_terminal.Focus_gained ->
      session.terminal_focused <- true;
      `Continue
  | Codex_terminal.Focus_lost ->
      session.terminal_focused <- false;
      `Continue
  | Codex_terminal.Unknown _ -> `Continue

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

let run ?(fd_in = Unix.stdin) ?(fd_out = Unix.stdout) options callbacks =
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
         else options.file_candidates) }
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
      terminal_focused = true;
      vim_enabled = false;
      vim_insert = false;
      surface = None;
      warnings = options.warnings;
      warnings_dismissed = false;
      current_theme =
        Option.value options.current_theme
          ~default:"catppuccin-mocha";
      blossom_eligible = options.initial_prompt = None;
      blossom_replay_start = None;
      dispatch = Codex_dispatch_surfaces.default_state;
      test_notification_at = None;
      turn_started = None;
      queued_messages = [];
      model_override = None;
      cwd_override = None;
      return_to_config = false;
      exit_label = "Session ID";
      copy_mode = false;
      approval_active = false;
      tty_state = None }
  in
  List.iter
    (fun text ->
      commit_cell session (Codex_history_cell.Warning { text }))
    options.warnings;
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
  Codex_terminal.install_resize_handler ();
  let tty = Codex_terminal.enter fd_in fd_out in
  session.tty_state <- Some tty;
  let exit_code = ref 0 in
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
             | None ->
                 (match session.test_notification_at with
                  | Some at when Unix.gettimeofday () >= at ->
                      session.test_notification_at <- None;
                      session.dispatch <-
                        { session.dispatch with
                          config_notice =
                            Some
                              "Test sent \xc2\xb7 check terminal/system settings" };
                      write session
                        (Codex_terminal.notify_sequence
                           Codex_terminal.Osc9 ~title:"Codex"
                           "Test notification");
                      paint session
                  | _ -> ());
                 (match session.blossom_replay_start with
                  | Some started
                    when Unix.gettimeofday () -. started < 7.6 ->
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
     Printf.eprintf "codex tui: %s\n" (Printexc.to_string exn));
  restore_once ();
  (match options.session_id with
   | Some id ->
       Codex_terminal.write_all fd_out
         (session.exit_label ^ ": " ^ id ^ "\n")
   | None -> ());
  !exit_code
