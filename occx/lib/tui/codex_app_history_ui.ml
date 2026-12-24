(* Terminal history, desktop handoff, and clear-screen UI
   helpers for the TUI app.  Owns rendering the fresh
   session header, clearing inline or alternate-screen UI
   state, and resetting transcript-related app state after
   /clear or Ctrl-L.  Owned-screen sessions keep committed
   cells as the render source and never enqueue
   terminal-scrollback rows here.
   Upstream: codex-rs/tui/src/app/history_ui.rs at 52baeae,
   whole body (27 residual declarations, incl. the three
   platform open_desktop_thread_url variants).
   ococ overlap: lib/mini.ml scrollback commit shape. *)

open Codex_style

let desktop_thread_opened_message =
  "Opened this session in the Desktop app."

type cell_kind =
  | View_image
  | Deprecation_notice of string
  | Startup_warnings
  | Session_info
  | Session_header
  | Clear_screen_header
  | Agent_message
  | Session_notice of string
  | Other_cell of string

type history_cell = {
  kind : cell_kind;
  mutable image_linked : bool;
}

type thread_params_mode = Embedded | Cloud | Other_mode

type output = {
  mutable overlay_transcript : bool;
  mutable redraw : bool;
  mutable print_cell : history_cell option;
  native_width : int option;
  mutable native_inserted : history_cell list;
}

type state = {
  mutable transcript_cells : history_cell list;
  mutable has_emitted_history_lines : bool;
  mutable overlay_present : bool;
  mutable initial_history_replay_buffer : bool;
  mutable deferred_history_lines : line list;
  mutable scrollback_has_older_history : bool;
  mutable backtrack_render_pending : bool;
  mutable skill_load_warnings : string list;
  mutable warning_dismissed : string list;
  mutable warning_synced_cells : int option;
  usage_history_insertion_blocked : bool;
  mutable pending_rate_limit_reset_hint : string option;
  model_display_name : string;
  current_reasoning_effort : string option;
  cwd : string;
  yolo_mode : bool;
  codex_cli_version : string;
  history_render_mode : string;
  only_local_environments : bool;
  ssh_session : bool;
  thread_params_mode : thread_params_mode;
}

type effect =
  | On_history_cell_inserted of history_cell
  | Merge_startup_warnings
  | Request_pending_usage_output_insertion
  | Overlay_insert_cell of history_cell
  | Insert_history_cell_lines of history_cell * int
  | Insert_history_cell_lines_with_replay_buffer of
      history_cell * int
  | Open_thread_link of string
  | Add_error_message of string
  | Add_info_message of string
  | Schedule_frame
  | Insert_history_lines of line list
  | Clear_pending_history_lines
  | Clear_visible_screen
  | Clear_scrollback_and_visible_screen_ansi
  | Set_viewport_y of int
  | Dismiss_turn_tips
  | Cancel_pending_key_chord
  | Clear_pending_rate_limit_reset_hint

let link_viewed_image state cell origin =
  if
    cell.kind = View_image && origin = Embedded
    && state.only_local_environments && not state.ssh_session
  then cell.image_linked <- true

let append_history_cell state output cell =
  let effects = ref [] in
  if output.overlay_transcript then (
    effects := [ Overlay_insert_cell cell ];
    output.redraw <- true);
  state.transcript_cells <- state.transcript_cells @ [ cell ];
  if output.native_width <> None
     && not (List.memq cell output.native_inserted)
  then (
    output.native_inserted <- cell :: output.native_inserted;
    output.print_cell <- Some cell)
  else output.redraw <- true;
  !effects

(* ThreadView::insert_history_cell *)
let thread_view_insert_history_cell state output cell =
  (* Global deprecations can be delivered again by hidden
     threads.  Scope deduplication to retained history so
     clearing or rebuilding a transcript can show the
     notice again. *)
  let duplicate_notice =
    match cell.kind with
    | Deprecation_notice notice ->
        List.exists
          (fun existing ->
            existing.kind = Deprecation_notice notice)
          state.transcript_cells
    | _ -> false
  in
  if duplicate_notice then []
  else
    let effects = ref [ On_history_cell_inserted cell ] in
    if cell.kind = Startup_warnings then
      effects := !effects @ [ Merge_startup_warnings ]
    else (
      let is_session_header = cell.kind = Session_info in
      effects := !effects @ append_history_cell state output cell;
      (* A committed cell can unblock a settled /usage card
         waiting behind a transient active cell or a
         provisional stream tail. *)
      effects :=
        !effects @ [ Request_pending_usage_output_insertion ];
      if is_session_header then
        effects := !effects @ [ Merge_startup_warnings ]);
    !effects

(* App::insert_history_cell *)
let insert_history_cell state output cell =
  link_viewed_image state cell state.thread_params_mode;
  thread_view_insert_history_cell state output cell

let render_inserted_history_cell state cell width =
  if state.initial_history_replay_buffer then
    [ Insert_history_cell_lines_with_replay_buffer (cell, width) ]
  else [ Insert_history_cell_lines (cell, width) ]

let pending_usage_output_insertion_blocked state =
  state.usage_history_insertion_blocked
  ||
  match List.rev state.transcript_cells with
  | last :: _ -> last.kind = Agent_message
  | [] -> false

let insert_pending_usage_output state output =
  match state.pending_rate_limit_reset_hint with
  | Some hint ->
      state.pending_rate_limit_reset_hint <- None;
      insert_history_cell state output
        { kind = Session_notice hint; image_linked = false }
  | None -> []

let insert_pending_usage_output_if_ready state output =
  if pending_usage_output_insertion_blocked state then []
  else insert_pending_usage_output state output

let insert_pending_usage_output_after_stream_shutdown state output =
  if state.usage_history_insertion_blocked then []
  else insert_pending_usage_output state output

let open_url_in_browser ~thread_id_of_url ~open_browser url =
  match thread_id_of_url url with
  | Some thread_id -> [ Open_thread_link thread_id ]
  | None -> (
      match open_browser url with
      | Ok () -> []
      | Error err ->
          [ Add_error_message
              (Printf.sprintf "Failed to open browser for %s: %s"
                 url err) ])

let desktop_thread_open_error_message err =
  Printf.sprintf
    "Failed to open this session in the Desktop app: %s. Install or launch the Desktop app and try again."
    err

let powershell_single_quoted_string value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      if c = '\'' then Buffer.add_string buf "''"
      else Buffer.add_char buf c)
    value;
  Buffer.add_char buf '\'';
  Buffer.contents buf

let windows_desktop_app_launch_script url =
  let url = powershell_single_quoted_string url in
  Printf.sprintf
    "\n$ErrorActionPreference = 'Stop'\n$url = %s\n\n$package = Get-AppxPackage -Name OpenAI.Codex -ErrorAction SilentlyContinue |\n    Where-Object { $_.PublisherId -in @('2p2nqsd0c76g0', '3k8sg7r9htsxt') } |\n    Select-Object -First 1\nif ($null -eq $package) {\n    Write-Error 'Desktop app package is not installed'\n    exit 1\n}\n\nStart-Process -FilePath $url\n"
    url

type platform = Macos | Windows | Other_platform

(* Command the platform variant runs; [run] executes it and
   reports (success, status_text, stderr). *)
let open_desktop_thread_url platform ~run url =
  match platform with
  | Macos -> (
      match run [ "open"; url ] with
      | Ok (true, _, _) -> Ok ()
      | Ok (false, status, _) ->
          Error (Printf.sprintf "`open %s` exited with %s" url status)
      | Error err ->
          Error (Printf.sprintf "failed to invoke `open`: %s" err))
  | Windows -> (
      let script = windows_desktop_app_launch_script url in
      match run [ "powershell.exe"; "-NoProfile"; "-Command"; script ]
      with
      | Ok (true, _, _) -> Ok ()
      | Ok (false, status, stderr) ->
          let stderr =
            Codex_async_question_state.trim stderr
          in
          if stderr = "" then
            Error
              (Printf.sprintf
                 "failed to launch the Desktop app through PowerShell with %s"
                 status)
          else Error stderr
      | Error err ->
          Error
            (Printf.sprintf
               "failed to launch the Desktop app through PowerShell: %s"
               err))
  | Other_platform ->
      Error "The Desktop app is only available on macOS and Windows"

let open_desktop_thread platform ~run thread_id =
  let url = Printf.sprintf "codex://threads/%s" thread_id in
  match open_desktop_thread_url platform ~run url with
  | Error err ->
      [ Add_error_message (desktop_thread_open_error_message err) ]
  | Ok () -> [ Add_info_message desktop_thread_opened_message ]

type session_header_cell = {
  model : string;
  effort : string option;
  cwd : string;
  version : string;
  yolo : bool;
}

(* Share the source-backed header between retained drawing
   and legacy terminal insertion. *)
let clear_ui_header_cell state version =
  { model = state.model_display_name;
    effort = state.current_reasoning_effort; cwd = state.cwd;
    version; yolo = state.yolo_mode }

let header_lines header width =
  let effort =
    match header.effort with
    | Some effort -> " " ^ effort
    | None -> ""
  in
  let yolo = if header.yolo then " YOLO" else "" in
  [ [ span
        (Codex_text.truncate_to_width
           (Printf.sprintf "Codex %s%s%s %s" header.model effort
              yolo header.cwd)
           width) ] ]

let clear_ui_header_lines_with_version state width version =
  header_lines (clear_ui_header_cell state version) width

let clear_ui_header_lines state width =
  clear_ui_header_lines_with_version state width
    state.codex_cli_version

let reset_terminal_display_state state =
  state.overlay_present <- false;
  state.warning_dismissed <- [];
  state.warning_synced_cells <- None;
  state.deferred_history_lines <- [];
  state.has_emitted_history_lines <- false;
  state.pending_rate_limit_reset_hint <- None;
  state.initial_history_replay_buffer <- false;
  state.scrollback_has_older_history <- false;
  state.backtrack_render_pending <- false;
  state.skill_load_warnings <- [];
  [ Dismiss_turn_tips; Cancel_pending_key_chord;
    Clear_pending_rate_limit_reset_hint ]

let start_cleared_display state output =
  let effects = reset_terminal_display_state state in
  state.transcript_cells <-
    List.filter
      (fun cell -> cell.kind <> Clear_screen_header)
      state.transcript_cells;
  let _header = clear_ui_header_cell state state.codex_cli_version in
  effects
  @ insert_history_cell state output
      { kind = Clear_screen_header; image_linked = false }

let queue_clear_ui_header state ~owned_screen ~width =
  if owned_screen then (
    if
      not
        (List.exists
           (fun cell ->
             cell.kind = Session_info
             || cell.kind = Session_header)
           state.transcript_cells)
    then
      state.transcript_cells <-
        { kind = Session_header; image_linked = false }
        :: state.transcript_cells;
    [ Schedule_frame ])
  else
    let header_lines = clear_ui_header_lines state width in
    if header_lines <> [] then (
      state.has_emitted_history_lines <- true;
      [ Insert_history_lines header_lines ])
    else []

let clear_terminal_ui state ~owned_screen ~alt_screen_active
    ~viewport_y ~width ~redraw_header =
  (* Drop queued history insertions so stale transcript
     lines cannot be flushed after /clear. *)
  let effects = ref [ Clear_pending_history_lines ] in
  if owned_screen || alt_screen_active then
    effects := !effects @ [ Clear_visible_screen ]
  else
    (* Some terminals do not reliably drop scrollback when
       purge and clear are separate backend commands;
       prefer a single ANSI sequence. *)
    effects :=
      !effects @ [ Clear_scrollback_and_visible_screen_ansi ];
  if viewport_y > 0 then
    (* Anchor the inline viewport at the top; inserting
       history lines shifts it down by the rendered height. *)
    effects := !effects @ [ Set_viewport_y 0 ];
  state.has_emitted_history_lines <- false;
  if redraw_header then
    effects :=
      !effects
      @ queue_clear_ui_header state ~owned_screen ~width;
  !effects

let reset_transcript_state_after_clear state =
  state.transcript_cells <- [];
  reset_terminal_display_state state

let reset_app_ui_state_after_clear state =
  reset_transcript_state_after_clear state
