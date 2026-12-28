(* macOS sleep monitor FFI, Windows color-response
   replay ranges, tmux mouse/options probing, transcript
   composer gap, frame scheduling and analytics plot
   painting.  Upstream: system_sleep/macos.rs (5 residual
   declarations),
   terminal_capabilities/terminal_probe/windows_replay.rs
   (5), terminal_capabilities/tmux.rs (5),
   transcript_view/composer_gap.rs (5),
   tui/frame_requester.rs (4 non-test; its cfg(test)
   test_dummy stays registered) and
   analytics/plot/painting.rs (4) non-test bodies at
   52baeae.  Host FFI/socket effects are explicit plans;
   constants follow upstream.  ococ overlap:
   tui_input/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed:
   SCDynamicStoreCopyValue, Timebase, notify_cancel,
   mach_timebase_info, SystemSleepMonitor,
   MAX_TERMINAL_COLOR_RESPONSE_BYTES, PASTE_START,
   PASTE_END, terminal_color_response_ranges,
   terminal_default_colors, PROBE_TIMEOUT,
   PROBE_IN_FLIGHT, sample_mouse, OPTIONS_FORMAT,
   read_options, rendered_composer_hint,
   composer_gap_has_content, fitting_composer_hint,
   show_copy_feedback, render_composer_gap, frame_now,
   schedule_frame_in, FrameScheduler, ONE_YEAR, row_y,
   partial_glyph, paint_bars, paint_axis *)

(* ---- system_sleep/macos.rs ---- *)

(* SystemConfiguration framework link. *)
let sc_dynamic_store_framework = "SystemConfiguration"
let sc_dynamic_store_copy_value = "SCDynamicStoreCopyValue"

type mach_timebase = {
  mt_numer : int;
  mt_denom : int;
}

let notify_cancel_name = "notify_cancel"
let mach_timebase_info_name = "mach_timebase_info"
let mach_absolute_time_name = "mach_absolute_time"

(* XNU publishes the last sleep in Mach absolute ticks.
   Instant uses the same uptime clock on macOS, so
   neither wall-clock changes nor time asleep count. *)
let last_sleep_sysctl = "kern.sleep_abs_time"

let mach_ticks_to_ns ticks timebase =
  if timebase.mt_denom = 0 then None
  else Some (ticks * timebase.mt_numer / timebase.mt_denom)

type macos_system_sleep_monitor = {
  mss_task_abort_on_drop : bool;
  mss_registration : string;
}

(* Each token wakes us to read current state; never
   interpret a wake as sleep.  SystemSleep sends only
   when observation reports a new sleep. *)
let macos_sleep_listen_plan ~wake_ok ~observed_new_sleep =
  if not wake_ok then `Stop
  else if observed_new_sleep then `Send_system_sleep
  else `Continue

(* ---- terminal_probe/windows_replay.rs ---- *)

let max_terminal_color_response_bytes = 1_024
let paste_start = "\x1b[200~"
let paste_end = "\x1b[201~"

(* Complete valid OSC 10/11 ranges map back to original
   INPUT_RECORDs so modifiers, UTF-16, mouse and focus
   replay without reconstruction.  Bracketed-paste
   payloads are skipped whole; an unterminated paste
   stops the scan.  [find_osc_end] is the host validator
   for one OSC response starting at the cursor. *)
let terminal_color_response_ranges ~find_subslice
    ~find_osc_end input =
  let len = String.length input in
  let starts_with_at pos prefix =
    pos + String.length prefix <= len
    && String.sub input pos (String.length prefix) = prefix
  in
  let rec loop cursor acc =
    if cursor >= len then List.rev acc
    else if starts_with_at cursor paste_start then
      let payload_start = cursor + String.length paste_start in
      match find_subslice input payload_start paste_end with
      | None -> List.rev acc
      | Some payload_end ->
          loop
            (payload_start + payload_end
             + String.length paste_end)
            acc
    else if not (starts_with_at cursor "\x1b]") then
      loop (cursor + 1) acc
    else
      match find_osc_end input cursor with
      | Some end_
        when end_ - cursor
             <= max_terminal_color_response_bytes ->
          loop end_ ((cursor, end_) :: acc)
      | _ -> loop (cursor + 1) acc
  in
  loop 0 []

(* Parse only real probe replies, never OSC-looking
   content inside a bracketed paste; first foreground
   (slot 10) and background (slot 11) win, both required. *)
let terminal_default_colors ~ranges ~parse_osc input =
  let foreground, background =
    List.fold_left
      (fun (fg, bg) range ->
        let response =
          String.sub input (fst range) (snd range - fst range)
        in
        ( (match fg with
           | Some _ -> fg
           | None -> parse_osc response 10),
          match bg with
          | Some _ -> bg
          | None -> parse_osc response 11 ))
      (None, None) ranges
  in
  match (foreground, background) with
  | Some fg, Some bg -> Some (fg, bg)
  | _ -> None

(* ---- terminal_capabilities/tmux.rs ---- *)

let tmux_probe_timeout_secs = 1
let tmux_probe_in_flight : bool ref = ref false

let mouse_capture_parse value =
  match
    Codex_markdown_table_render.trim_whitespace value
  with
  | "0" | "off" -> Some "Disabled"
  | "1" | "on" -> Some "Enabled"
  | _ -> None

(* A failed refresh preserves the last confirmed policy,
   including mouse off.  tmux clears the socket execute
   bits when its last client detaches: avoid spawning
   commands (and filling show-messages) on an idle
   server.  if-shell -F evaluates a format without a
   shell; display-message (and its hook) runs only on
   change. *)
let sample_mouse_plan ~has_target ~socket_executable
    ~previous =
  if not has_target then `Preserve previous
  else if not socket_executable then `Preserve previous
  else `Probe_if_shell previous

let tmux_options_format =
  "#{extended-keys-format}\t#{mouse}\t#{allow-passthrough}\t\
   #{client_termname}\t#{client_termtype}\t\
   #{client_termfeatures}"

type tmux_options = {
  to_extended_keys_format : string option;
  to_mouse_capture : string;
  to_passthrough_all : bool;
  to_client_termname : string option;
  to_client_termtype : string option;
  to_client_termfeatures : string option;
}

(* read_options: display-message -p, optional -t pane,
   the tab format.  Unparseable output keeps defaults;
   empty format is None; mouse parses or defaults
   Enabled; terminal fields read only when passthrough
   is all (tmux drops uploads from hidden panes
   otherwise). *)
let read_options_args pane =
  [ "display-message"; "-p" ]
  @ (match pane with Some p -> [ "-t"; p ] | None -> [])
  @ [ tmux_options_format ]

let read_options_parse output =
  let trimmed =
    let rec trim s =
      if
        s <> ""
        && (s.[String.length s - 1] = '\r'
            || s.[String.length s - 1] = '\n')
      then trim (String.sub s 0 (String.length s - 1))
      else s
    in
    trim output
  in
  match String.split_on_char '\t' trimmed with
  | format :: mouse :: rest ->
      let passthrough, term, kind, features =
        match rest with
        | [ "all"; term; kind; features ] ->
            (true, Some term, Some kind, Some features)
        | _ -> (false, None, None, None)
      in
      { to_extended_keys_format =
          (let f =
             Codex_markdown_table_render.trim_whitespace
               format
           in
           if f = "" then None else Some f);
        to_mouse_capture =
          Option.value (mouse_capture_parse mouse)
            ~default:"Enabled";
        to_passthrough_all = passthrough;
        to_client_termname = term;
        to_client_termtype = kind;
        to_client_termfeatures = features }
  | _ ->
      { to_extended_keys_format = None;
        to_mouse_capture = "Enabled";
        to_passthrough_all = false; to_client_termname = None;
        to_client_termtype = None;
        to_client_termfeatures = None }

(* ---- transcript_view/composer_gap.rs ---- *)

let rendered_composer_hint composer_tip =
  Option.map fst composer_tip

(* A hint fits only while following, with no active
   interaction, non-empty, and width + 2 within area. *)
let fitting_composer_hint ~following ~active_interaction
    ~hint_width ~width =
  following && (not active_interaction) && hint_width > 0
  && hint_width + 2 <= width

(* Unexpired copy feedback decides content by its line
   width at width-1; otherwise follow control or a
   fitting hint. *)
let composer_gap_has_content ~feedback_unexpired
    ~feedback_width ~follow_control ~hint_fits =
  if feedback_unexpired then feedback_width > 0
  else follow_control || hint_fits

(* Busy never replaces pending feedback; pending has no
   expiry, other results expire. *)
let show_copy_feedback_plan ~result ~existing_pending =
  if result = "Busy" && existing_pending then `Keep_existing
  else if result = "Pending" then `Store_no_expiry
  else `Store_with_expiry

(* Render clears the tip, drops expired feedback, and an
   absent/empty area still renders the follow control
   with no area. *)
let render_composer_gap_plan ~feedback_expired ~area =
  [ "composer_tip_none" ]
  @ (if feedback_expired then [ "copy_feedback_none" ] else [])
  @ (match area with
     | None | Some (0, _) | Some (_, 0) ->
         [ "render_follow_control_none" ]
     | Some _ -> [ "render_gap" ])

(* ---- tui/frame_requester.rs ---- *)

(* Same clock as sleep_until, including paused Tokio
   time. *)
let frame_now_source = "tokio::time::Instant::now().into_std()"

let schedule_frame_in_plan ~now_ms ~duration_ms =
  now_ms + duration_ms

type frame_scheduler = {
  fs_receiver : string;
  fs_draw_tx : string;
  fs_max_fps : int;
}

(* Coalescing scheduler: draw notifications clamp to
   120 FPS; the earliest deadline wins; no immediate draw
   on receipt; all senders dropped exits. *)
let frame_scheduler_default =
  { fs_receiver = "unbounded"; fs_draw_tx = "broadcast";
    fs_max_fps = 120 }

let frame_scheduler_one_year_secs = 60 * 60 * 24 * 365

let frame_scheduler_next_deadline ~current ~draw_at =
  match current with
  | None -> Some draw_at
  | Some cur -> Some (min cur draw_at)

let frame_scheduler_target ~now ~next_deadline =
  Option.value next_deadline
    ~default:(now + frame_scheduler_one_year_secs)

(* ---- analytics/plot/painting.rs ---- *)

let plot_row_y ~direction ~baseline ~row =
  match direction with
  | "Negative" -> baseline + row + 1
  | _ -> baseline - row - 1

(* Reversing the complementary lower block paints a
   top-anchored partial refund. *)
let partial_glyph ~direction level =
  let glyphs =
    [| " "; "\xe2\x96\x81"; "\xe2\x96\x82"; "\xe2\x96\x83";
       "\xe2\x96\x84"; "\xe2\x96\x85"; "\xe2\x96\x86";
       "\xe2\x96\x87"; "\xe2\x96\x88" |]
  in
  let index =
    if direction = "Negative" && level < 8 then 8 - level
    else level
  in
  glyphs.(max 0 (min 8 index))

(* Bars: step divides plot width by count, bar width is
   two-thirds of step clamped 1..12, centered in step. *)
let paint_bars_geometry ~axis_width ~plot_width ~count ~index =
  let left = axis_width + (index * plot_width / count) in
  let step =
    ((index + 1) * plot_width / count)
    - (index * plot_width / count)
  in
  let bar_width = max 1 (min 12 (step * 2 / 3)) in
  (left + ((step - bar_width) / 2), bar_width, step)

(* Axis is a dim horizontal line from axis_width; ticks
   at peak and zero, plus half-peak when height >= 4. *)
let paint_axis_plan ~axis_width ~width ~baseline ~height
    ~peak =
  ( (axis_width, width, baseline, "\xe2\x94\x80", "dim"),
    [ (1, peak); (baseline, 0.0) ]
    @ if axis_width > 0 && height >= 4 then
        [ (1 + (height / 2), peak /. 2.0) ]
      else [] )
