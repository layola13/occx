(* Interactive session state + frame painting (split
   from codex_interactive_session for the line cap):
   options/callbacks contract, session record, bottom
   override surfaces, blossom overlay, paint. The
   session loop re-exports these types for the
   integrator. *)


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
  picker_selected_hints : string list;
  picker_indent : int;
  picker_keep_composer : bool;
  picker_on_select : string -> slash_outcome;
}

and slash_outcome = Codex_local_dispatch.slash_outcome =
  | Slash_done of string list
  | Slash_notice of string list
  | Slash_quit
  | Slash_clear
  | Slash_picker of picker_spec
  | Slash_skills_list
  | Slash_model_change of {
      model_id : string;
      model_label : string;
      effort : string;
      session_only : bool;
    }
    (* reasoning picker result: session label/notice
       plus config persistence unless session-only *)
  | Slash_permission_requested of string
    (* preset label: session permission state for
       /status + picker current marker *)
  | Slash_skills_toggle
  | Slash_unhandled

(* Turn context for the integrator's run_turn: emit_delta
   streams, emit_cell commits, request_approval runs the
   overlay, poll_input drains keys (Esc/Ctrl-C interrupt). *)
type turn_context = {
  emit_delta : string -> unit;
  emit_cell : Codex_history_cell.cell -> unit;
  emit_exec :
    duration_ms:int option ->
    command:string -> output:string -> exit_code:int -> unit;
    (* exec tool cell supply (entry 157/146): the root
       turn runner calls this per exec_command result
       instead of dropping the tool cell *)
  emit_patch : summary:string -> unit;
    (* apply_patch tool cell supply (entry 157) *)
  emit_mcp_tool_call :
    server:string -> tool:string -> output:string -> unit;
  request_approval :
    Codex_approval.request -> Codex_approval.decision;
  request_user_input :
    Codex_elicitation_surface.request ->
    Codex_elicitation_surface.answer list option;
    (* elicitation form; None = esc interrupt. The
       integrator wires the tools runtime handler to
       this instead of a raw terminal prompt. *)
  request_elicitation :
    Codex_elicitation_surface.elicitation_request ->
    Codex_elicitation_surface.elicitation_outcome;
    (* MCP server elicitation form; the integrator wires
       the MCP elicitation handler to this. *)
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
  warnings : Codex_picker_surfaces.warning_entry list;
    (* retained startup warnings; integrator supply,
       config deprecations derived tui-side when empty *)
  resume_sessions : Codex_picker_surfaces.resume_entry list;
    (* /resume rows; selection via run_slash "resume" *)
  current_theme : string option;
    (* current theme; selection via run_slash "theme" *)
  first_run : bool;
    (* first-run getting-started guidance cell *)
  tooltip : string option;
    (* startup tooltip text supplied by the integrator *)
  usage_notice : Codex_usage_notice.notice option;
    (* rate-limit quota notice supply (entry 150) *)
  initial_resume_id : string option;
    (* resumed/forked thread whose rollout transcript is
       replayed into the waterfall at startup; without it
       codex resume showed a blank history *)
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
    usage_notice = None;
    initial_resume_id = None;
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
  | Resume_surface of Codex_picker_surfaces.resume_filter_state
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
  mutable picker_back : (picker_spec * int) list;
    (* nested picker stack: esc returns to the parent
       picker (model -> reasoning -> advanced) *)
  mutable permission_override : string option;
    (* preset chosen in /permissions this session;
       drives /status Permissions + current marker *)
  mutable interrupt_requested : bool;
  mutable spinner_frame : int;
  mutable last_title : string;
  mutable terminal_focused : bool;
  mutable vim_enabled : bool;
  mutable vim_insert : bool;
  mutable surface : surface option;
  mutable warnings : Codex_picker_surfaces.warning_entry list;
  mutable warnings_dismissed : bool;
  mutable dismissed_warnings : string list;
  mutable model_warning_added : bool;
  mutable selection : Codex_selection_surface.state;
  mutable last_plain_lines : string list;
  mutable last_painted_lines : string list;
  mutable last_painted_cursor : int * int;
  mutable goal : (string * float) option;
  mutable exit_arm_until : float;
  mutable elicitation_active : bool;
  mutable pending_review : string option;
  mutable browsing : bool;
  mutable browsing_origin_detailed : bool;
    (* presentation to restore when browsing cancels
       (app_backtrack/browsing.rs BrowsingOrigin): esc
       from detailed enters browsing non-detailed and
       esc back restores detailed; esc-esc browsing
       origin is the normal presentation *)
  mutable side_mode : bool;
  mutable saved_main_chat : Codex_chatwidget.t option;
  mutable saved_warnings :
    Codex_picker_surfaces.warning_entry list;
  mutable suppress_interrupt_cell : bool;
  mutable copy_toast_until : float;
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
  mutable copy_mode : Codex_copy_mode_surface.state option;
  mutable scroll_back : int;
  mutable approval_active : bool;
  mutable tty_state : Codex_terminal.tty option;
  mutable resume_rows : Codex_picker_surfaces.resume_entry list;
  mutable last_turn_text : string;
  mutable turn_tips : Codex_tooltip_pool.turn_tip_state;
  mutable turn_tip_text : string option;
    (* committed completion-tip cell text, removed on
       the next turn (upstream tip is not history) *)
  mutable leader_pending : bool;
    (* ctrl-x leader chord awaiting completion *)
  mutable last_composer_activity_ms : int option;
    (* last editor-context key/paste time; delayed
       approval/question prompts surface only after the
       typing-idle delay (bottom_pane shell/status
       state approval_placement, close round C bucket 1) *)
  paint_lock : Mutex.t;
    (* serialises paints: the turn worker paints the
       approval overlay while the main thread paints the
       Working spinner; interleaved diff paints would
       corrupt last_painted_lines and drop rows *)
}
let write session s = Codex_terminal.write_all session.fd_out s
let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0)
let record_composer_activity session =
  session.last_composer_activity_ms <- Some (now_ms ())
(* Live wiring (close round C bucket 1): prompt placement
   delegates to the pinned bottom-pane shell/status
   decision; Delayed means shortcut letters are still
   composer text, never an approval decision. *)
let prompt_placement session =
  Codex_bottom_pane_shell_status_state.approval_placement
    ~last_activity_ms:session.last_composer_activity_ms
    ~now_ms:(now_ms ())
(* Live wiring (close round C bucket 1): queued follow-up
   preview paint delegates to the pinned pending-input
   preview (wrap, 3-row limit with ellipsis, header and
   edit hint); the previous inline paint put a multiline
   or overlong queued message on one frame row, losing
   content past the width and breaking the frame. *)
let queued_preview_lines ~width queued_messages =
  match queued_messages with
  | [] -> []
  | msgs ->
      "" :: Codex_bottom_pane_popup_preview_status_state.preview_lines
              ~width
              { Codex_bottom_pane_popup_preview_status_state
                .empty_preview with
                queued_messages = msgs;
                edit_binding = Some "shift+\xe2\x86\x90" }
let title_base session =
  let cwd = session.options.cwd in
  let base = Filename.basename cwd in
  if base = "" || base = "/" then cwd else base
let spinner_frames =
  [| "\xe2\xa0\x99"; "\xe2\xa0\xb9"; "\xe2\xa0\xb8"; "\xe2\xa0\xbc";
     "\xe2\xa0\xb4"; "\xe2\xa0\xa6"; "\xe2\xa0\xa7"; "\xe2\xa0\x87";
     "\xe2\xa0\x8f"; "\xe2\xa0\x8b" |]
(* braille spinner, oracle title frames ⠙ ⠹ ... *)
(* Terminal title delegation (close round E): an inline
   /title override projects exactly its items; a pending
   approval shows Action Required through the activity
   module (only while animations/spinner are enabled);
   otherwise the spinner + project base is unchanged. *)
let title_override session =
  match session.app.chat.status_surface.title with
  | None -> None
  | Some items ->
      let chat = session.app.chat in
      let value = function
        | "project-name" | "current-dir" -> title_base session
        | "thread-name" -> (
            match chat.thread_name with Some n -> n | None -> "")
        | "thread-title" -> (
            match (chat.thread_name, chat.thread_id) with
            | Some n, _ -> n
            | None, Some id -> id
            | None, None -> "")
        | "thread-id" -> (
            match chat.thread_id with Some id -> id | None -> "")
        | "model" | "model-with-reasoning" ->
            Option.value session.model_override
              ~default:session.options.model_label
        | "run-state" ->
            if chat.status_turn.running then "Working" else "Ready"
        | _ -> ""
      in
      Some
        (items
         |> Codex_chatwidget_status_surface_state.project_items
         |> List.map value
         |> List.filter (fun v -> v <> "")
         |> String.concat " \xc2\xb7 ")

let set_title session working =
  let animations =
    Codex_dispatch_surfaces.toggle_of session.dispatch "animations"
  in
  let approval_title, _, _ =
    Codex_chatwidget_activity_rendering_aux_state.terminal_title
      ~project:(title_base session)
      ~approval_pending:session.approval_active
      ~spinner_setting:animations ~animations
  in
  let base =
    match title_override session with
    | Some title -> title
    | None -> title_base session
  in
  let spinner =
    spinner_frames.(
      session.spinner_frame mod Array.length spinner_frames)
  in
  let title =
    match title_override session with
    | Some _ ->
        (* inline /title override wins over config *)
        if
          session.approval_active
          && approval_title <> title_base session
        then approval_title
        else if working && base <> "" then
          spinner ^ " " ^ base
        else base
    | None -> (
        match
          Codex_keymap_statusline_config_wiring
          .configured_title_items ()
        with
        | Some items ->
            Codex_keymap_statusline_config_wiring
            .title_of_items items ~working
              ~approval_pending:session.approval_active
              ~spinner ~project:(title_base session)
              ~cwd_display:session.options.cwd_display
              ~model_label:session.options.model_label
              ~thread_name:session.app.chat.thread_name
              ~thread_id:session.app.chat.thread_id
        | None ->
            if
              session.approval_active
              && approval_title <> title_base session
            then approval_title
            else if working && base <> "" then
              spinner ^ " " ^ base
            else base)
  in
  if title <> session.last_title then (
    session.last_title <- title;
    write session (Codex_terminal.title_sequence title))
(* Desktop notification (entry 22): enabled/method/
   condition from config; unfocused-only by default,
   always when configured. Test notification forces. *)
let notify_user ?(force = false) session message =
  let settings = Codex_session_supply.notification_settings () in
  if
    settings.notify_enabled
    && (force || settings.notify_always
        || not session.terminal_focused)
  then
    write session
      (Codex_terminal.notify_sequence settings.notify_method
         ~title:"Codex" message)
let set_program_status session status =
  write session
    (Codex_terminal_title_status.set_program_status_ansi ~id:None
       ~status ~iterm_detail:"" ~emit_iterm_status:false)
let visible_warnings session =
  List.filter
    (fun entry ->
      not
        (List.mem entry.Codex_picker_surfaces.warning_text
           session.dismissed_warnings))
    session.warnings
let bottom_override session =
  match session.surface with
  | Some (Theme_surface { filter; selected; start }) ->
      Some
        (Codex_picker_surfaces.theme_lines ~start
           ~width:session.width
           ?home:(Sys.getenv_opt "HOME")
           ~codex_home:(Codex_session_supply.codex_home ())
           ~filter ~selected
           ~current:session.current_theme ())
  | Some (Warnings_surface { index }) ->
      Some
        (if visible_warnings session = [] then
           [ "  Warnings"; ""; "  No warnings"; ""; ""; "";
             ""; ""; ""; ""; "";
             "  k keep & next \xc2\xb7 esc dismiss & close \xc2\xb7 ^o copy \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 warning \xc2\xb7 \xe2\x86\x93 scroll" ]
         else
           Codex_picker_surfaces.warnings_lines
             ~width:session.width
             ~warnings:(visible_warnings session) ~index)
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
          picker_selected_hints = [];
          picker_indent = 0;
          picker_keep_composer = false;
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
      | Some (spec, selected) when not spec.picker_keep_composer ->
          Some (picker_lines ~width:session.width spec selected)
      | _ -> None)
(* Warning notice forms decided by
   Codex_composer_inline_status (warning_notice.rs
   labels); the full form is the session label and the
   render layer picks a narrower form by width.  The
   show_warning_notice gating there is not wired: the
   live gate is visible_warnings plus the hint-row
   layout, registered as wiring debt. *)
let warning_notice_host =
  { Codex_composer_inline_status.popup_none = true;
    passive_line_shown = true;
    hint_override = false;
    flash_visible = false;
    history_search_open = false;
    vim_query_open = false;
    quit_hint_visible = false;
    shortcut_label = "f2" }

let warning_label session =
  let visible = visible_warnings session in
  if visible = [] then None
  else
    match
      Codex_composer_inline_status.warning_labels
        warning_notice_host (List.length visible)
    with
    | full :: _ -> Some full
    | [] -> None

(* Blossom overlay: settled pose above the composer on
   the startup transcript; replay phase/opacity after
   a click. Reduced motion (animations=false) hides
   the stage entirely (render_first_screen). Returns
   (x, y, stage_width, lines, opacity). *)
let blossom_overlay session =
  (* empty_state_policy.rs: non-startup content dismisses
     the blossom until a new thread; evaluate every paint
     because turn cells bypass commit_cell *)
  (if
     session.app.chat.transcript.streaming <> None
     || List.exists
          (function
            | Codex_history_cell.Warning _
            | Codex_history_cell.Session_info _ -> false
            | _ -> true)
          session.app.chat.transcript.committed
   then session.blossom_eligible <- false);
  if
    (not session.blossom_eligible)
    || not
         (Codex_dispatch_surfaces.toggle_of session.dispatch
            "animations")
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
        let phase, opacity =
          match session.blossom_replay_start with
          | None ->
              ( Codex_blossom_render.settled_phase,
                Codex_blossom_render.static_opacity )
          | Some started ->
              let elapsed = Unix.gettimeofday () -. started in
              ( Codex_blossom_render.replay_phase elapsed,
                Codex_blossom_render.replay_opacity elapsed )
        in
        Some
          ( x,
            y,
            w,
            Codex_blossom_render.stage_lines ~columns:w ~rows:h
              ~phase,
            opacity )
let paint_screen_unlocked session screen =
  session.last_plain_lines <- screen.Codex_render.screen_lines;
  let screen =
    if Codex_selection_surface.is_empty session.selection then screen
    else
      { screen with
        Codex_render.screen_styled_lines =
          List.mapi
            (fun row styled ->
              Codex_selection_surface.highlight_row
                ~plain_lines:screen.screen_lines
                ~width:session.width
                session.selection ~row
                ~plain:
                  (Option.value
                     (List.nth_opt screen.screen_lines row)
                     ~default:"")
                ~styled)
            screen.screen_styled_lines }
  in
  (* Incremental paint: only changed rows are rewritten
     (upstream ratatui diffing); a full-screen rewrite per
     animation tick flickers.  Unchanged frame = no bytes. *)
  let lines = screen.Codex_render.screen_styled_lines in
  let cursor =
    (screen.Codex_render.screen_cursor_row,
     screen.Codex_render.screen_cursor_col)
  in
  if lines = session.last_painted_lines
     && cursor = session.last_painted_cursor
  then ()
  else if
    List.length lines = List.length session.last_painted_lines
    && session.last_painted_lines <> []
  then (
    let buf = Buffer.create 1024 in
    Buffer.add_string buf Codex_terminal.sync_output_begin;
    Buffer.add_string buf Codex_terminal.hide_cursor;
    List.iteri
      (fun i (old_line, line) ->
        if old_line <> line then
          Buffer.add_string buf
            (Printf.sprintf "\x1b[%d;1H\x1b[2K%s" (i + 1) line))
      (List.combine session.last_painted_lines lines);
    Buffer.add_string buf
      (Printf.sprintf "\x1b[%d;%dH" (fst cursor + 1) (snd cursor + 1));
    Buffer.add_string buf Codex_terminal.show_cursor;
    Buffer.add_string buf Codex_terminal.sync_output_end;
    session.last_painted_lines <- lines;
    session.last_painted_cursor <- cursor;
    write session (Buffer.contents buf))
  else (
    session.last_painted_lines <- lines;
    session.last_painted_cursor <- cursor;
    write session (Codex_render.paint_screen screen))

let paint_screen session screen =
  Mutex.lock session.paint_lock;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock session.paint_lock)
    (fun () -> paint_screen_unlocked session screen)

(* Turn tips (entry 43/55): working tip after 30s,
   completion tip every 3rd completed turn (max 2),
   gated by tui.show_tooltips and an empty composer
   with no modal/popup (app/turn_tips.rs). *)
let tip_rand bound = if bound <= 0 then 0 else Random.int bound

let working_tip_line session =
  if
    (not (Codex_session_supply.tooltips_enabled ()))
    || session.surface <> None || session.picker <> None
    || session.app.chat.composer.popup <> None
    || not (Codex_composer.is_empty session.app.chat.composer)
    || session.queued_messages <> []
  then None
  else
    let state, tip =
      Codex_tooltip_pool.current_tip session.turn_tips
        ~now:(Unix.gettimeofday ())
        ~content_width:(max 0 (session.width - 4))
        ~rand:tip_rand
    in
    session.turn_tips <- state;
    match tip with
    | Some (Codex_tooltip_pool.Working_tip, rendered) ->
        Some
          ("  \xe2\x94\x94 Tip: "
           ^ Codex_markdown.inline_plain rendered)
    | _ -> None

let remove_turn_tip session =
  match session.turn_tip_text with
  | None -> ()
  | Some text ->
      session.turn_tip_text <- None;
      let chat = session.app.chat in
      session.app <-
        { session.app with
          chat =
            { chat with
              transcript =
                { chat.transcript with
                  committed =
                    List.filter
                      (fun cell ->
                        cell
                        <> Codex_history_cell.Session_info
                             { text })
                      chat.transcript.committed } } }

(* Activity-row registration for completed tool supply
   (close round E): the root turn runner supplies only
   completed exec/patch/mcp results, so the row is
   started and completed in the same callback; pending
   paint is reachable through on_activity_started when a
   tool-start supply lands (registered gap, not faked). *)
let register_completed_activity session ~label ~result =
  let chat = session.app.chat in
  let id =
    label ^ "#" ^ string_of_int (List.length chat.activity_rows)
  in
  let turn =
    match chat.thread_id with Some id -> id | None -> ""
  in
  session.app <-
    { session.app with
      chat =
        Codex_chatwidget.on_activity_completed
          (Codex_chatwidget.on_activity_started chat ~id ~turn
             ~label)
          ~id ~result }
(* Live wiring (closing round G): the Working head line
   is the pinned status-indicator widget surface
   (compact elapsed 1m 05s / 1h 02m 03s, narrow-width
   hint compaction), not a local sprintf.  The animated
   activity glyph stays the motion.rs blink prefix;
   reduced motion passes elapsed 0 and no glyph. *)
let working_line ~width ~animations ~elapsed_s ~glyph =
  let module W = Codex_widgets_markdown_text_state in
  let widget =
    W.status_new ~animations ~shimmer:false ~progress:false 0
  in
  let timer = W.timer_new 0 in
  W.timer_reset timer 0 (max 0 elapsed_s * 1000);
  let prefix = if animations then glyph ^ " " else "" in
  let avail = max 0 (width - Codex_text.display_width prefix) in
  match W.status_lines widget timer 0 avail with
  | head :: _ -> prefix ^ head
  | [] -> prefix ^ "Working"

let paint session =
  match session.surface with
  | Some (Keymap_surface { tab; filter; selected }) ->
      let lines =
        Codex_picker_surfaces.keymap_lines ~width:session.width
          ~height:session.height ~tab ~filter ~selected
      in
      paint_screen session
        (Codex_render.screen_of_styled
           ~height:session.height ~cursor_row:0 ~cursor_col:0
           (Codex_render.style_override_lines lines))
  | Some (Resume_surface state) ->
      let lines =
        Codex_picker_surfaces.resume_lines ~width:session.width
          ~height:session.height ~filter:state.resume_search
          ~selected:state.resume_selected ~state
          ~cwd:session.options.cwd session.resume_rows
      in
      paint_screen session
        (Codex_render.screen_of_styled
           ~height:session.height ~cursor_row:0 ~cursor_col:0
           (Codex_render.style_override_lines lines))
  | _ ->
      (* wheel-up on a transcript that fits must not enter
         the scrolled state (oracle tip14 wheelup: no
         follow pill); clamp before computing scrolled *)
      (if session.scroll_back > 0 then
         let lines, _ =
           Codex_render.transcript_styled_lines_with_spans
             ~width:session.width
             ~version:session.options.version
             ~cwd_display:session.options.cwd_display
             ~hide_warnings:true
             ~raw_mode:session.dispatch.raw_mode
             ~hide_header:session.side_mode session.app
         in
         if List.length lines <= session.height - 5 then
           session.scroll_back <- 0);
      let scrolled =
        session.scroll_back > 0 && session.surface = None
        && session.picker = None && session.copy_mode = None
        && session.turn_started = None
      in
      let above_composer, hint_blank =
        match session.picker with
        | Some (spec, selected) when spec.picker_keep_composer ->
            (* full-access confirmation sits above the
               composer (oracle perm14full frame) *)
            ( picker_lines ~width:session.width spec selected
              @ [ ""; "" ],
              false )
        | _ ->
        if scrolled then
          let follow =
            "\xe2\x86\x93 Back to bottom \xc2\xb7 esc"
          in
          (* follow control is centred (oracle wheel frame) *)
          ( [ String.make
                (max 0
                   ((session.width
                     - Codex_text.display_width follow)
                    / 2))
                ' '
              ^ follow;
              "" ],
            false )
        else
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
             | None ->
                 if Unix.gettimeofday () < session.copy_toast_until
                 then
                   let toast =
                     "Copy sent to terminal \xc2\xb7 paste to verify"
                   in
                   ( [ String.make
                         (max 0
                            (session.width - 1
                             - Codex_text.display_width toast))
                         ' '
                       ^ toast;
                       "" ],

                     false )
                 else
                   (match session.options.usage_notice with
                    | Some notice -> (
                        match
                          Codex_usage_notice.gated_line
                            ~width:session.width
                            ~now:(Unix.gettimeofday ())
                            ~modal_or_popup:
                              (session.surface <> None
                               || session.picker <> None
                               || session.app.chat.composer.popup
                                  <> None)
                            ~following:(session.scroll_back = 0)
                            ~active_interaction:
                              (not
                                 (Codex_selection_surface.is_empty
                                    session.selection)
                               || session.copy_mode <> None)
                            ~backtrack:session.browsing notice
                        with
                        | Some line -> ([ "  " ^ line; "" ], false)
                        | None -> ([], false))
                    | None -> ([], false))
             | Some started ->
                 (* motion.rs: reduced motion drops the
                    activity glyph and the shimmer, and no
                    animation tick repaints the elapsed
                    (oracle animations=false frame) *)
                 let animations =
                   Codex_dispatch_surfaces.toggle_of
                     session.dispatch "animations"
                 in
                 let elapsed =
                   if animations then
                     int_of_float (Unix.gettimeofday () -. started)
                   else 0
                 in
                 let working_label, _, _ =
                   Codex_chatwidget_activity_rendering_aux_state
                   .session_status ~running:true
                     ~background_terminals:0
                     ~foreground:
                       (List.length
                          (Codex_chatwidget.pending_activity_ids
                             session.app.chat))
                 in
                 let working =
                   let glyph =
                     let phase =
                       int_of_float
                         ((Unix.gettimeofday () -. started) *. 1000.0)
                       / 600
                     in
                     if phase mod 2 = 0 then "\xe2\x80\xa2"
                     else "\xe2\x97\xa6"
                   in
                   let line =
                     working_line ~width:session.width ~animations
                       ~elapsed_s:elapsed ~glyph
                   in
                   if working_label = "Working" then line
                   else if animations then
                     Printf.sprintf
                       "%s %s (%ds \xe2\x80\xa2 esc to interrupt)"
                       glyph working_label elapsed
                   else
                     Printf.sprintf
                       "%s (%ds \xe2\x80\xa2 esc to interrupt)"
                       working_label elapsed
                 in
                 let queued =
                   queued_preview_lines ~width:session.width
                     session.queued_messages
                 in
                 let tip =
                   match working_tip_line session with
                   | Some line -> [ line ]
                   | None -> []
                 in
                 (working :: tip @ queued @ [ ""; "" ], false))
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
      let footer_override =
        if session.leader_pending then
          (* leader chord hint (oracle leaderp frame) *)
          [ "  ^x then \xc2\xb7 p presets \xc2\xb7 esc cancel" ]
        else if
          not
            (Codex_selection_surface.is_empty session.selection)
        then
          (* transcript_view/footer.rs selection_hint:
             first fitting candidate at footer width *)
          let candidates =
            [ "^c copy \xc2\xb7 enter copy & follow \xc2\xb7 esc clear";
              "enter copy & follow \xc2\xb7 esc clear";
              "enter copy+\xe2\x86\x93 \xc2\xb7 esc";
              "esc clear" ]
          in
          [ "  "
            ^ Option.value
                (List.find_opt
                   (fun c ->
                     Codex_text.display_width c
                     <= session.width - 2)
                   candidates)
                ~default:"" ]
        else if session.copy_mode <> None then
          Codex_copy_mode_surface.footer_lines
            (Option.get session.copy_mode)
        else if scrolled then
          let base = "  enter/esc latest \xc2\xb7 ? shortcuts" in
          [ (match warning_label session with
             | None -> base
             | Some label ->
                 base
                 ^ String.make
                     (max 1
                        (session.width - 1
                         - Codex_text.display_width base
                         - Codex_text.display_width label))
                     ' '
                 ^ label) ]
        else if session.browsing then
          [ "  Browsing \xc2\xb7 \xe2\x86\x91\xe2\x86\x93/jk scroll \xc2\xb7 \xe2\x86\x90\xe2\x86\x92/hl prompts \xc2\xb7 ^t details \xc2\xb7 \xe2\x86\xb5 rewind \xc2\xb7 esc back" ]
        else if session.side_mode then
          [ (let base =
               " Side from main thread \xc2\xb7 ^/ to switch \xc2\xb7 ^c to close"
             in
             match warning_label session with
             | None -> base
             | Some label ->
                 base
                 ^ String.make
                     (max 4
                        (session.width - 1
                         - Codex_text.display_width base
                         - Codex_text.display_width label))
                     ' '
                 ^ label) ]
        else []
      in
      (* copy-mode reveal scroll + target highlight *)
      let transcript_scroll, highlight_span, hide_worked_row =
        match session.copy_mode with
        | None when scrolled ->
            let lines, _ =
              Codex_render.transcript_styled_lines_with_spans
                ~width:session.width
                ~version:session.options.version ~cwd_display
                ~hide_warnings:true
                ~raw_mode:session.dispatch.raw_mode
                ~hide_header:session.side_mode session.app
            in
            let total = List.length lines in
            let bottom_lines, _, _ =
              Codex_render.bottom_block_lines
                ~width:session.width ~model_label
                ~cwd_display
                ?bottom_override:(bottom_override session)
                ~above_composer ~hint_blank ~footer_override
                session.app
            in
            let avail =
              max 0
                (session.height
                 - min (session.height - 1)
                     (List.length bottom_lines))
            in
            (* scrolled bottom is one row taller than the
               latest frame; scroll_back counts from the
               normal latest position *)
            let latest = max 0 (total - avail - 1) in
            if session.scroll_back > latest then
              session.scroll_back <- latest;
            (Some (latest - session.scroll_back), None, None)
        | None -> (None, None, None)
        | Some copy_state ->
            let lines, cell_spans =
              Codex_render.transcript_styled_lines_with_spans
                ~width:session.width
                ~version:session.options.version ~cwd_display
                ~hide_warnings:true
                ~raw_mode:session.dispatch.raw_mode
                ~hide_header:session.side_mode session.app
            in
            let total = List.length lines in
            let bottom_lines, _, _ =
              Codex_render.bottom_block_lines
                ~width:session.width ~model_label
                ~cwd_display ?bottom_override:(bottom_override session)
                ~above_composer ~hint_blank ~footer_override
                session.app
            in
            let avail =
              max 0
                (session.height
                 - min (session.height - 1)
                     (List.length bottom_lines))
            in
            (match
               Codex_copy_mode_surface.span
                 ~width:session.width ~cell_spans copy_state
                 session.app.chat.transcript.committed
             with
             | None -> (None, None, None)
             | Some (first, stop) ->
                 let scroll =
                   Codex_copy_mode_surface.reveal ~avail ~total
                     ~first ~stop ~scroll:copy_state.scroll
                 in
                 session.copy_mode <-
                   Some { copy_state with scroll };
                 let highlight_stop =
                   match
                     Codex_copy_mode_surface.current copy_state
                   with
                   | Some
                       { kind =
                           Codex_copy_mode_surface.Code_block _
                           | Codex_copy_mode_surface.Blockquote _;
                         _ } ->
                       stop - 1
                   | _ -> stop
                 in
                 (* completion/worked separator only shows
                    at the latest position (oracle copy-down
                    frame blanks it when scrolled up) *)
                 let hide_worked_row =
                   if scroll >= max 0 (total - avail) then None
                   else
                     cell_spans
                     |> List.find_map (fun (i, start, _) ->
                            match
                              List.nth_opt
                                session.app.chat.transcript
                                  .committed i
                            with
                            | Some
                                (Codex_history_cell.Session_info
                                   { text })
                              when String.length text >= 13
                                   && String.sub text 0 13
                                      = "  Worked for " ->
                                Some (start - scroll)
                            | _ -> None)
                 in
                 ( Some scroll,
                   Some (first, highlight_stop),
                   hide_worked_row ))
      in
      let screen =
        Codex_render.screen_of_app ~width:session.width
          ~height:session.height
          ~version:session.options.version
          ~cwd_display
          ~status_cwd_display:
            (cwd_display
             ^ if session.side_mode then " \xc2\xb7 Agent" else "")
          ~hide_header:session.side_mode
          ~model_label
          ~vim_label:
            (match session.goal with
             | Some (_, started) ->
                 Printf.sprintf "Pursuing goal (%ds)"
                   (int_of_float (Unix.gettimeofday () -. started))
             | None ->
                 if session.dispatch.plan_mode then "Plan mode"
                 else if session.vim_enabled then
                   if session.vim_insert then "Vim: Insert"
                   else "Vim: Normal"
                 else "")
          ~raw_mode:session.dispatch.raw_mode
          ~raw_model:
            (Codex_session_supply.model_of_label model_label)
          ?bottom_override:(bottom_override session)
          ?warning_label:
            (if session.app.chat.composer.popup <> None then None
             else warning_label session)
          ~hide_warnings:true ?blossom:(blossom_overlay session)
          ~above_composer ~hint_blank
          ~footer_override ?transcript_scroll
          ?highlight_span
          session.app
      in
      let screen =
        match hide_worked_row with
        | Some row when row >= 0 && row < session.height ->
            { screen with
              Codex_render.screen_lines =
                List.mapi
                  (fun i l -> if i = row then "" else l)
                  screen.Codex_render.screen_lines;
              screen_styled_lines =
                List.mapi
                  (fun i l -> if i = row then "" else l)
                  screen.Codex_render.screen_styled_lines }
        | _ -> screen
      in
      paint_screen session screen
(* Finalize the streaming agent tail into committed
   history (whitespace-only tail dropped). *)
let finalize_streaming session =
  let chat = session.app.chat in
  let transcript =
    match chat.transcript.streaming with
    | Some (Codex_history_cell.Agent_streaming_tail { text })
      when String.trim text = "" ->
        Codex_history_cell.discard_stream chat.transcript
    | _ -> Codex_history_cell.finalize_stream chat.transcript
  in
  session.app <-
    { session.app with chat = { chat with transcript } }
let commit_cell session cell =
  session.scroll_back <- 0;
  (* non-startup content dismisses the blossom *)
  (match cell with
   | Codex_history_cell.Warning _
   | Codex_history_cell.Session_info _ -> ()
   | _ -> session.blossom_eligible <- false);
  (* Waterfall order: a committed cell (tool result,
     patch, notice) lands after the agent text streamed
     so far, never before it -- finalize the streaming
     tail first (upstream agent message item completes
     before the tool cell), and later deltas start a
     fresh tail below the cell. *)
  finalize_streaming session;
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
  (* Live wiring (close round C): the worked-for separator
     delegates to the pinned history/transcript aux state's
     completion_label (duration_label + same-day stamp);
     elapsed rounds as before (%.0f) before delegating. *)
  let tm = Unix.localtime (Unix.gettimeofday ()) in
  let stamp =
    ( tm.Unix.tm_year + 1900,
      tm.Unix.tm_mon + 1,
      tm.Unix.tm_mday,
      tm.Unix.tm_hour,
      tm.Unix.tm_min )
  in
  "  "
  ^ Codex_history_transcript_aux_state.completion_label
      ~elapsed:(Some (int_of_float (elapsed +. 0.5)))
      ~completed:stamp ~viewed:stamp
      ~format:Codex_history_transcript_aux_state.Twelve_hour
      ~metrics:None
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
