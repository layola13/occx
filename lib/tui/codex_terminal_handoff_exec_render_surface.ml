(* Terminal handoff + exec-cell render surface.
   Upstream: tui.rs (21 residual declarations) and
   exec_cell/render.rs (12) non-test bodies at 52baeae.  Terminal
   host effects are explicit state plus ordered effect lists;
   ANSI sequences, guard order and wording follow upstream.
   ococ overlap: tui_notty/mini paint and tui_message exec-cell
   shapes registered only; handoff policy and ellipsis layout
   are codex surface. *)

(* ---- tui.rs ---- *)

type initialized_terminal = {
  terminal_id : string;
  enhanced_keys_supported : bool;
  prefer_inline_screen : bool;
  probed_kitty_graphics : bool option;
  stderr_guard_installed : bool;
}

let initialized_terminal_new ~terminal_id ~enhanced_keys_supported
    ~prefer_inline_screen ~probed_kitty_graphics =
  { terminal_id; enhanced_keys_supported; prefer_inline_screen;
    probed_kitty_graphics; stderr_guard_installed = true }

(* EnableAlternateScroll / DisableAlternateScroll crossterm commands. *)
type enable_alternate_scroll = Enable_alternate_scroll
type disable_alternate_scroll = Disable_alternate_scroll

let enable_alternate_scroll_ansi Enable_alternate_scroll = "\x1b[?1007h"
let disable_alternate_scroll_ansi Disable_alternate_scroll = "\x1b[?1007l"

let alternate_scroll_winapi_error name =
  Error
    (Printf.sprintf
       "tried to execute %s using WinAPI; use ANSI instead" name)

let enable_alternate_scroll_winapi Enable_alternate_scroll =
  alternate_scroll_winapi_error "EnableAlternateScroll"

let disable_alternate_scroll_winapi Disable_alternate_scroll =
  alternate_scroll_winapi_error "DisableAlternateScroll"

let alternate_scroll_ansi_supported = true

type raw_mode_restore = Drain_and_disable | Disable | Keep
type keyboard_restore = Pop_stack | Reset_after_exit
type terminal_handoff = Restore | Keep_screen | Picker

type handoff_effect =
  | Ensure_virtual_terminal_processing
  | Release_alt_input
  | Disable_modify_other_keys
  | Restore_alt_screen of keyboard_restore
  | Disable_bracketed_paste
  | Disable_focus_change
  | Drain_exit_reports
  | Flush_input_buffer
  | Disable_raw_mode

(* restore_common effect order for the handoff branch. *)
let restore_common_effects ~alt_active raw_mode keyboard handoff =
  let screen =
    match handoff with
    | Keep_screen when alt_active ->
        [ Release_alt_input; Disable_modify_other_keys ]
    | Restore | Keep_screen | Picker -> [ Restore_alt_screen keyboard ]
  in
  [ Ensure_virtual_terminal_processing ] @ screen
  @ [ Disable_bracketed_paste; Disable_focus_change ]
  @ (match raw_mode with
     | Drain_and_disable -> [ Drain_exit_reports; Flush_input_buffer;
                              Disable_raw_mode ]
     | Disable -> [ Disable_raw_mode ]
     | Keep -> [])

type position = { x : int; y : int }

let cursor_position_with_crossterm result =
  match result with
  | Ok pos -> (pos, [])
  | Error err ->
      ( { x = 0; y = 0 },
        [ Printf.sprintf
            "failed to read initial cursor position; defaulting to origin: %s"
            err ] )

type deferred_clear = Thread_switch | Replay

type wrap_policy = Pre_wrap | No_wrap

type pending_history_lines = {
  lines : string list;
  wrap_policy : wrap_policy;
  finalized_stream : bool;
}

type notification_condition = Unfocused | Always
type notification_method = string

type tui_state = {
  alt_screen_enabled : bool;
  alt_screen_active : bool;
  primary_selection : bool;
  notification_backend : string option;
  notification_condition : notification_condition;
  pending_history : pending_history_lines list;
  clear_on_draw : deferred_clear option;
  shortcut_hud_area : (int * int * int * int) option;
  link_hover_mouse : bool;
  detect_backend : notification_method -> string;
}

let is_alt_screen_enabled st = st.alt_screen_enabled
let is_alt_screen_active st = st.alt_screen_active
let primary_selection_available st = st.primary_selection

let set_notification_settings st method_ condition =
  { st with notification_backend = Some (st.detect_backend method_);
            notification_condition = condition }

let set_notification_condition st condition =
  { st with notification_condition = condition }

let should_emit_notification condition terminal_focused =
  match condition with Unfocused -> not terminal_focused | Always -> true

type drain_result = Drain_ok | Drain_timed_out | Drain_error of string
type poll = Poll_pending | Poll_ready

(* discard_pending_input_after_thread_transition *)
let discard_pending_input_after_thread_transition st drain =
  let st = { st with link_hover_mouse = false } in
  match drain with
  | Drain_timed_out -> (st, [ "pause_for_input_drain" ], Poll_pending)
  | Drain_error err ->
      ( st,
        [ "pause_for_input_drain";
          "warn: failed to discard input after thread transition: " ^ err;
          "resume_events"; "schedule_screen_size_recheck:0" ],
        Poll_ready )
  | Drain_ok ->
      ( st,
        [ "pause_for_input_drain"; "resume_events";
          "schedule_screen_size_recheck:0" ],
        Poll_ready )

let insert_history_hyperlink_lines_with_wrap_policy st lines wrap_policy =
  if lines = [] then (st, [])
  else
    let pending_history =
      match List.rev st.pending_history with
      | last :: rest when last.wrap_policy = wrap_policy ->
          List.rev ({ last with lines = last.lines @ lines } :: rest)
      | _ ->
          st.pending_history
          @ [ { lines; wrap_policy; finalized_stream = false } ]
    in
    ({ st with pending_history }, [ "schedule_frame" ])

let insert_history_lines_with_wrap_policy st lines wrap_policy =
  insert_history_hyperlink_lines_with_wrap_policy st lines wrap_policy

let insert_history_lines st lines =
  insert_history_lines_with_wrap_policy st lines Pre_wrap

let mark_pending_history_finalized st =
  match List.rev st.pending_history with
  | [] -> st
  | last :: rest ->
      { st with
        pending_history =
          List.rev ({ last with finalized_stream = true } :: rest) }

let has_pending_finalized_stream st =
  List.exists (fun batch -> batch.finalized_stream) st.pending_history

let clear_pending_history_lines st =
  let st = { st with pending_history = [] } in
  if st.clear_on_draw = Some Replay then { st with clear_on_draw = None }
  else st

let shortcut_hud_contains st column row =
  match st.shortcut_hud_area with
  | None -> false
  | Some (x, y, width, height) ->
      column >= x && column < x + width && row >= y && row < y + height

(* draw_with_shortcut_hud: install hud, draw, restore (host draw_fn). *)
let draw_with_shortcut_hud st ~height ~hud_present draw_result =
  let _ = height in
  let effects =
    (if hud_present then [ "install_shortcut_hud" ] else [])
    @ [ "draw" ]
    @ (if hud_present then [ "restore_shortcut_hud" ] else [])
  in
  (st, effects, draw_result)

(* Windows console mode bits (wincon.h). *)
let enable_processed_output = 0x0001
let enable_virtual_terminal_processing = 0x0004

(* enable_for_handle decision core. *)
let enable_for_handle ~handle_invalid ~get_mode ~set_mode_ok =
  if handle_invalid then Ok []
  else
    match get_mode with
    | None -> Ok []
    | Some mode ->
        let requested =
          enable_processed_output lor enable_virtual_terminal_processing
        in
        if mode land requested = requested then Ok []
        else if set_mode_ok then Ok [ mode lor requested ]
        else Error "last_os_error"

(* ---- exec_cell/render.rs ---- *)

let tool_call_max_lines = 5
let user_shell_tool_call_max_lines = 50
let max_interaction_preview_chars = 80

type output_lines_params = {
  line_limit : int;
  only_err : bool;
  include_angle_pipe : bool;
  include_prefix : bool;
}

type command_display = { display_lines : string list; hidden_details : bool }

type exec_call = {
  call_id : string;
  command : string list;
  parsed : string list;
  output : (int * string list) option;
  source : string;
  start_time_present : bool;
  duration_ms : int option;
  interaction_input : string option;
}

type exec_cell = { calls : exec_call list; animations_enabled : bool }

let new_active_exec_command ~call_id ~command ~parsed ~source
    ~interaction_input ~animations_enabled =
  { calls =
      [ { call_id; command; parsed; output = None; source;
          start_time_present = true; duration_ms = None; interaction_input } ];
    animations_enabled }

let replace_all s old repl =
  let ls = String.length s and lo = String.length old in
  let buf = Buffer.create ls in
  let rec go i =
    if i + lo <= ls && String.sub s i lo = old then begin
      Buffer.add_string buf repl; go (i + lo)
    end else if i < ls then begin
      Buffer.add_char buf s.[i]; go (i + 1)
    end
  in
  go 0; Buffer.contents buf

let summarize_interaction_input input =
  let sanitized =
    replace_all (replace_all input "\n" "\\n") "`" "\\`"
  in
  if String.length sanitized <= max_interaction_preview_chars then sanitized
  else String.sub sanitized 0 max_interaction_preview_chars ^ "..."

let format_unified_exec_interaction ~bash_script command input =
  let command_display =
    match bash_script with
    | Some script -> script
    | None -> String.concat " " command
  in
  match input with
  | Some data when data <> "" ->
      Printf.sprintf "Interacted with `%s`, sent `%s`" command_display
        (summarize_interaction_input data)
  | _ -> Printf.sprintf "Waited for `%s`" command_display

(* dimmed_output_line: ANSI-parsed spans all gain DIM; text is retained. *)
type styled_line = { text : string; dim : bool }

let dimmed_output_line raw = { text = raw; dim = true }

let transcript_hint = "ctrl + t to view transcript"

let output_ellipsis_text omitted =
  let noun = if omitted = 1 then "line" else "lines" in
  Printf.sprintf "\xe2\x80\xa6 +%d %s (%s)" omitted noun transcript_hint

let ellipsis_line omitted =
  let noun = if omitted = 1 then "line" else "lines" in
  { text = Printf.sprintf "\xe2\x80\xa6 +%d %s" omitted noun; dim = true }

let output_ellipsis_line omitted =
  { text = output_ellipsis_text omitted; dim = true }

let output_ellipsis_line_with_prefix omitted prefix =
  let prefix_text = match prefix with Some p -> p.text | None -> "" in
  { text = prefix_text ^ output_ellipsis_text omitted; dim = true }

(* output_ellipsis_row_count: wrapped row count at [width], at least 1.
   Width is display columns; the ellipsis text is counted by bytes of
   its ASCII tail plus one column for the ellipsis glyph. *)
let output_ellipsis_row_count omitted width prefix =
  let line = output_ellipsis_line_with_prefix omitted prefix in
  let display_width =
    String.length line.text - 2 (* ellipsis: 3 bytes, 1 column *)
  in
  let width = max 1 width in
  max 1 ((display_width + width - 1) / width)

(* output_preview_lines delegates to the hyperlink preview with the
   total line count; dimming is applied per line first. *)
let output_preview_lines ~total lines width =
  let _ = width in
  let dimmed = List.map dimmed_output_line lines in
  (dimmed, total)

let activity_marker ~start_time_present ~animations_enabled ~indicator =
  let _ = (start_time_present, animations_enabled) in
  match indicator with Some marker -> marker | None -> "\xe2\x80\xa2"

type prefixed_block = {
  initial_prefix : string;
  subsequent_prefix : string;
}

let prefixed_block_new initial_prefix subsequent_prefix =
  { initial_prefix; subsequent_prefix }

(* Display width of the layout prefixes: box-drawing glyphs are one
   column each; count codepoints, not bytes. *)
let display_width s =
  let rec go i acc =
    if i >= String.length s then acc
    else
      let c = Char.code s.[i] in
      let step =
        if c < 0x80 then 1 else if c < 0xe0 then 2
        else if c < 0xf0 then 3 else 4
      in
      go (i + step) (acc + 1)
  in
  go 0 0

let prefixed_block_wrap_width block total_width =
  let prefix_width =
    max (display_width block.initial_prefix)
      (display_width block.subsequent_prefix)
  in
  max 1 (total_width - prefix_width)

type exec_display_layout = {
  command_continuation : prefixed_block;
  command_continuation_max_lines : int;
  output_block : prefixed_block;
}

let exec_display_layout_new command_continuation
    command_continuation_max_lines output_block =
  { command_continuation; command_continuation_max_lines; output_block }

let exec_display_layout =
  exec_display_layout_new
    (prefixed_block_new "  \xe2\x94\x82 " "  \xe2\x94\x82 ") 2
    (prefixed_block_new "  \xe2\x94\x94 " "    ")
