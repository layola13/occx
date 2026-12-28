(* Screen-size policy and monitor, Windows key sequence,
   UI-tree layout constraints/flex/output and the unarchive
   prompt.  Upstream: tui/screen_size.rs (3 residual
   declarations), tui/size_monitor.rs (3),
   tui/windows_key_sequence.rs (3),
   ui_tree/render/constraints.rs (4),
   ui_tree/render/flex.rs (4), ui_tree/render/output.rs
   (3) and unarchive_prompt.rs (4) non-test bodies at
   52baeae.  (tui/terminal_stderr.rs residual is cfg(test)
   only and stays registered.)  Host effects are explicit
   plans; constants follow upstream.  ococ overlap:
   tui_notty/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed: ScreenSizePolicy,
   screen_size_for_event, defer_screen_size, CHECK_INTERVAL,
   MOUSE_CHECK_INTERVAL, set_active, SEQUENCE,
   SEQUENCE_TIMEOUT, has_buffered_input, Constraints,
   spacing_limit, with_extra, LayoutPass, vertical_space,
   row_background_width, Shares, layout_band, LayoutTree,
   LineBox, PositionedRun, UnarchiveChoice,
   run_unarchive_prompt, PromptScreenGuard, UnarchivePrompt *)

(* ---- tui/screen_size.rs ---- *)

type screen_size_policy = {
  ssp_pending_recheck_at : int option;
  ssp_pending_draw_size : (int * int) option;
  ssp_deferred_size : (int * int) option;
}

let transcript_reflow_debounce_ms = 75

(* Resize schedules a recheck and uses its size; Draw/
   FocusGained before the deadline reschedule a frame,
   after it act as Resume; Resume re-reads the terminal;
   input events keep the cached size and never set the
   pending draw size. *)
let screen_size_for_event_plan ~event ~recheck_due =
  match event with
  | "Resize" -> `Event_size_observe_pending
  | "Resume" -> `Terminal_size_observe_pending
  | "Draw" | "FocusGained" ->
      if recheck_due then `As_resume
      else `Deferred_or_cached_pending
  | _ -> `Cached_no_pending

let defer_screen_size_plan size = Some size

(* ---- tui/size_monitor.rs ---- *)

let size_check_interval_ms = 500
let mouse_check_interval_secs = 2

(* Toggling activity bumps the generation (wrapping) and
   clears pending and mouse state; poisoned locks recover. *)
let size_monitor_set_active_plan ~active ~generation =
  (active, generation + 1, None, None)

(* ---- tui/windows_key_sequence.rs ---- *)

let windows_key_sequence =
  [ "Esc"; "["; "1"; "3"; ";"; "2"; "u" ]

let windows_key_sequence_timeout_ms = 50

let has_buffered_input ~pending ~ready =
  pending <> [] || ready <> []

(* ---- ui_tree/render/constraints.rs ---- *)

type layout_pass = { lp_heights : ((string * int) * (int * int)) list }

type constraints = {
  c_pass : layout_pass;
  c_cells : int;
  c_visible : int;
  c_in_aligned_row : bool;
  c_fill_background : bool;
  c_height : string;
}

type height = Measure | Grow of int

let spacing_limit height limit =
  match height with
  | Measure -> limit
  | Grow _ -> max 0 (limit - 1)

let height_with_extra height extra =
  match height with Grow _ -> Grow extra | Measure -> Measure

(* ---- ui_tree/render/flex.rs ---- *)

(* Vertical space ends at the spacing limit; Measure
   visits nothing. *)
let vertical_space_plan ~start ~count ~height ~limit =
  let stop = min (start + count) (spacing_limit height limit) in
  (stop, height <> Measure)

let row_background_width ~fill_background ~has_background
    ~cells ~visible =
  if fill_background && has_background then min cells visible
  else 0

type shares = { sh_space : int; sh_count : int; sh_used : int }

(* Gap bounds at cells+1; spare collapses when spacers
   grow; justify distributes spare leading/between, with
   between zeroed for a single child. *)
let layout_band_plan ~cells ~gap ~children ~spacers ~spare
    ~justify =
  let gap = min gap (cells + 1) in
  let gaps = max 0 (children - 1) in
  let spare = if spacers > 0 then 0 else spare in
  let leading, between =
    match justify with
    | "Center" -> (spare / 2, 0)
    | "End" -> (spare, 0)
    | "Between" -> (0, spare)
    | _ -> (0, 0)
  in
  (gap, gaps, leading, (if gaps = 0 then 0 else between),
   spacers = 0 && (justify = "Center" || justify = "End"))

(* ---- ui_tree/render/output.rs ---- *)

type positioned_run = {
  pr_x : int;
  pr_cells : int;
  pr_content : string;
  pr_paint : string;
}

type line_box = {
  lb_runs : positioned_run list;
  lb_overflow : (int * string) option;
}

type layout_tree = {
  lt_size : int * int;
  lt_lines : line_box list;
}

(* ---- unarchive_prompt.rs ---- *)

type unarchive_choice = Unarchive | Cancel | Quit

(* Stream end quits; mouse and focus-lost skip the redraw,
   other non-key events redraw. *)
let run_unarchive_prompt_plan = function
  | "End" -> `Quit
  | "Key" -> `Handle_key
  | "Mouse" | "FocusLost" -> `Continue_no_draw
  | _ -> `Redraw

type prompt_screen_guard = { psg_entered_alt_screen : bool }

type unarchive_prompt = {
  up_thread_id : string;
  up_action : string;
  up_highlighted : unarchive_choice;
}
