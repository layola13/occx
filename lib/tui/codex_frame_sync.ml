(* Synchronized-output frame wrapping + Modifier::HIDDEN
   painting, round 10.
   Upstream: codex-rs/tui at 52baeae.  Synchronized
   output is crossterm's SynchronizedUpdate trait
   (openai-oss-forks crossterm rev dba8a0c, Cargo.lock)
   used as stdout().sync_update(|_| ...) at exactly
   these call sites: tui.rs Tui::draw, Tui::
   draw_with_resize_reflow, draw_ambient_pet_image,
   draw_pet_picker_preview_image,
   flush_history_before_draw (only when a deferred
   replay clear is pending), run_with_paused_input
   (KeepScreen alt-screen repaint only); lib.rs
   run_ratatui_app screen-policy switch; startup_draft.rs
   StartupDraft::new owned-screen switch.  recap/player.rs
   brackets frames by hand and its Terminal::drop sends
   EndSynchronizedUpdate unconditionally.  Nothing else
   wraps: Terminal::draw_with_size itself does not emit
   DECSET 2026 (round 9), clear_ambient_pet_image is
   unwrapped, enter_alt_screen is wrapped only by its
   callers.  HIDDEN: ratatui 0.30.2 Modifier::HIDDEN
   (bit 128, Codex_buffer.mod_hidden); no code in the
   upstream tree sets it (grep: zero Modifier::HIDDEN /
   .hidden() uses) and custom_terminal.rs ModifierDiff::
   queue has no arm for it, so this module transcribes
   the painting consequences of that absence.
   ococ reuse: mini/mini_live + tui_notty are the paint
   engine at wiring; Codex_paint_exec draw/modifier_diff
   and Codex_terminal sync constants are reused, per
   CONTRACT section 6.  New-written: wrapping plans,
   call-site inventory, nesting/completeness semantics,
   HIDDEN consequences. *)

module B = Codex_buffer
module P = Codex_paint_exec

(* ---- DECSET 2026 alphabet ---- *)

let begin_bytes = Codex_terminal.sync_output_begin (* CSI ?2026h *)
let end_bytes = Codex_terminal.sync_output_end (* CSI ?2026l *)

let wrap_frame frame_bytes = begin_bytes ^ frame_bytes ^ end_bytes

(* crossterm SynchronizedUpdate::sync_update semantics,
   pinned: queue Begin, run the closure, queue End,
   flush, return the closure's value.  The double `??`
   at every upstream call site is the shape: outer
   io::Result from begin/end/flush, inner result from
   the closure.  A closure error does NOT skip End --
   the terminal is never left in synchronized mode by
   an erroring frame; a Begin error means the closure
   never runs; an End error skips the flush.  The fork
   source is not vendored locally, so the deciding
   golden (byte capture of an erroring draw) is
   registered in COVERAGE.md. *)
type sync_step =
  | Queue_begin
  | Run_closure
  | Queue_end
  | Flush_stdout

let sync_update_plan = [ Queue_begin; Run_closure; Queue_end; Flush_stdout ]

type sync_outcome =
  | Completed (* closure value returned *)
  | Begin_failed (* closure not run, no End *)
  | End_failed (* closure ran, flush skipped *)
  | Flush_failed

let sync_outcome ~begin_ok ~end_ok ~flush_ok =
  if not begin_ok then Begin_failed
  else if not end_ok then End_failed
  else if not flush_ok then Flush_failed
  else Completed

(* Nesting is real and uncounted: DECSET 2026 is a
   boolean mode in the terminal, crossterm keeps no
   depth counter, so an inner End commits the outer
   frame early.  Reachable nestings upstream:
   draw -> enter_alt_screen -> flush_history_before_draw
   (deferred clear) and lib.rs/startup_draft sync
   closures -> redraw_if_visible -> Tui::draw. *)
let nested_wrap inner_frame outer_prefix outer_suffix =
  begin_bytes ^ outer_prefix ^ wrap_frame inner_frame ^ outer_suffix
  ^ end_bytes

(* PTY-reader completeness predicate (cli daemon_startup
   and tui worktree_stack tests): output is only
   inspected once the last synchronization marker is an
   End, i.e. no Begin is left unmatched at the tail. *)
let last_marker_is_end output =
  let find_last needle =
    let n = String.length output and m = String.length needle in
    let rec go i acc =
      if i + m > n then acc
      else if String.sub output i m = needle then go (i + 1) (Some i)
      else go (i + 1) acc
    in
    go 0 None
  in
  match (find_last begin_bytes, find_last end_bytes) with
  | None, None -> true
  | Some _, None -> false
  | None, Some _ -> true
  | Some b, Some e -> e > b

let has_unmatched_begin output = not (last_marker_is_end output)

(* ---- call-site inventory ---- *)

type wrap_site = {
  site : string;
  inside : string list; (* work performed inside the bracket *)
  outside_before : string list; (* deliberately precomputed *)
  condition : string;
}

let wrap_sites =
  [ { site = "tui.rs Tui::draw";
      inside =
        [ "prepared resume apply (unix)";
          "apply_deferred_clear";
          "enter_alt_screen when owned and not alt";
          "set_viewport_area + clear for pending viewport";
          "grow_viewport scroll";
          "clear_visible_screen on sixel resize";
          "clear_for_viewport_change";
          "flush_pending_history_lines";
          "suspend cursor-y update";
          "terminal.draw_with_size (render, diff, paint, \
           image redraw, cursor, swap, backend flush)" ];
      outside_before =
        [ "refresh_mouse_policy";
          "take_event_screen_size";
          "prepare_resume_action";
          "pending_viewport_area (cursor-position query must \
           not race the event reader)";
          "ensure_virtual_terminal_processing" ];
      condition = "every frame" };
    { site = "tui.rs Tui::draw_with_resize_reflow";
      inside =
        [ "prepared resume apply";
          "apply_deferred_clear (unconditional)";
          "enter_alt_screen when owned";
          "update_inline_viewport_for_resize_reflow";
          "flush_pending_history_lines";
          "invalidate_viewport when reflow/history overlap";
          "terminal.draw_with_size" ];
      outside_before =
        [ "refresh_mouse_policy"; "prepare_resume_action";
          "ensure_virtual_terminal_processing" ];
      condition = "feature-gated reflow draw path" };
    { site = "tui.rs draw_ambient_pet_image";
      inside = [ "render_ambient_pet_image on backend" ];
      outside_before =
        [ "mark_pet_placeholders";
          "ensure_virtual_terminal_processing" ];
      condition = "request present or previous state non-default" };
    { site = "tui.rs draw_pet_picker_preview_image";
      inside = [ "render_pet_picker_preview_image on backend" ];
      outside_before =
        [ "mark_pet_placeholders";
          "ensure_virtual_terminal_processing" ];
      condition = "every preview draw" };
    { site = "tui.rs flush_history_before_draw";
      inside = [ "apply_deferred_clear"; "flush_pending_history_lines" ];
      outside_before = [];
      condition =
        "only with a deferred replay clear; plain history \
         flush is unwrapped" };
    { site = "tui.rs run_with_paused_input";
      inside =
        [ "leave_alt_screen_for_handoff";
          "restore_keep_raw(Restore)";
          "enter_alt_screen";
          "terminal.draw repainting the visible frame";
          "restore_keep_raw(KeepScreen)" ];
      outside_before =
        [ "pause_for_handoff"; "clear_frame_images";
          "clone previous_buffer" ];
      condition = "alt screen active and handoff is KeepScreen" };
    { site = "lib.rs run_ratatui_app screen-policy switch";
      inside =
        [ "set_alt_screen_enabled"; "set_owned_screen";
          "startup_draft.redraw_if_visible" ];
      outside_before = [ "determine_alt_screen_mode" ];
      condition = "alt-screen or owned-screen policy changed" };
    { site = "startup_draft.rs StartupDraft::new";
      inside = [ "set_owned_screen"; "pump.redraw_if_visible" ];
      outside_before = [ "terminal.clear"; "Tui::new" ];
      condition = "once, first composer frame" };
    { site = "recap/player.rs Terminal::draw (manual)";
      inside =
        [ "CSI ?7l line-wrap off"; "background SGR";
          "optional CSI 2J"; "cell/overlay/hint bytes";
          "SGR reset + CSI ?7h" ];
      outside_before = [ "terminal size query"; "viewport compute" ];
      condition = "every recap frame; one write_all + flush" } ]

(* Sites that look like frames but are NOT wrapped --
   transcribed so wiring does not add brackets upstream
   does not emit. *)
let unwrapped_sites =
  [ ("custom_terminal.rs draw_with_size",
     "bracket is the caller's; round-9 frame_plan has no \
      sync ops");
    ("tui.rs clear_ambient_pet_image",
     "renders with request None directly on the backend");
    ("tui.rs enter_alt_screen / leave_alt_screen",
     "wrapped only when the caller already is");
    ("tui.rs flush_history_before_draw without deferred clear",
     "plain history flush writes unwrapped");
    ("custom_terminal.rs clear family",
     "clear_visible_screen / scrollback purge flush \
      immediately, no bracket") ]

(* recap frame byte shape, exact prefix/suffix from
   player.rs: wrap-off only inside the frame so Ctrl+Z
   yields a normal shell; on terminals without sync
   support the 2J is skipped for cell frames covering
   the viewport (blank-screen exposure). *)
let recap_frame_prefix = "\x1b[?2026h\x1b[?7l\x1b[48;2;3;10;24m"
let recap_frame_suffix = "\x1b[0m\x1b[?7h\x1b[?2026l"

let recap_wrap ~needs_clear body =
  recap_frame_prefix
  ^ (if needs_clear then "\x1b[2J" else "")
  ^ body ^ recap_frame_suffix

(* recap Terminal::drop recovery: EndSynchronizedUpdate
   is sent unconditionally (even if no frame is open --
   DECSET reset is idempotent), then ResetColor,
   EnableLineWrap, leave alt screen. *)
let recap_drop_bytes =
  end_bytes ^ "\x1b[0m" ^ "\x1b[?7h"

(* Frame plan with the bracket placed: the round-9
   draw_with_size ops all sit inside one sync_update;
   backend flush is inside, stdout flush is the
   sync_update flush after End. *)
type wrapped_frame_op =
  | Sync_begin
  | Frame_op of P.frame_op
  | Sync_end
  | Stdout_flush

let wrapped_frame_plan input =
  [ Sync_begin ]
  @ List.map (fun op -> Frame_op op) (P.frame_plan input)
  @ [ Sync_end; Stdout_flush ]

(* ---- Modifier::HIDDEN painting ---- *)

let mod_hidden = B.mod_hidden (* 128 *)

(* crossterm Attribute::Hidden / NoHidden exist in the
   output alphabet (SGR 8 / 28) but ModifierDiff never
   queues them: there is no arm in either the removed
   or the added half. *)
let hidden_sgr = 8
let no_hidden_sgr = 28
let hidden_bytes = "\x1b[8m"
let no_hidden_bytes = "\x1b[28m"

(* The diff consequence, stated as a checkable law:
   toggling only HIDDEN emits no paint commands, in
   either direction, whatever the other bits are. *)
let hidden_toggle_emits_nothing from =
  P.modifier_diff ~from ~to_:(from lxor mod_hidden) = []
  || List.for_all
       (fun cmd ->
         P.render_command cmd <> hidden_bytes
         && P.render_command cmd <> no_hidden_bytes)
       (P.modifier_diff ~from ~to_:(from lxor mod_hidden))

let modifier_diff_never_emits_hidden ~from ~to_ =
  List.for_all
    (fun cmd ->
      let bytes = P.render_command cmd in
      bytes <> hidden_bytes && bytes <> no_hidden_bytes)
    (P.modifier_diff ~from ~to_)

(* draw() state still tracks the bit: a HIDDEN-only
   change counts as a modifier change (diff queued,
   zero commands), the tracked modifier becomes the
   cell's, and the symbol is Printed normally -- a
   hidden cell is fully visible on screen.  Only
   ClearToEnd's Reset and the unconditional final Reset
   would clear a real SGR 8 set by other means. *)
type hidden_paint_facts = {
  symbol_printed : bool;
  sgr8_emitted : bool;
  modifier_state_updated : bool;
  cleared_by_final_reset : bool;
}

let hidden_cell_facts =
  { symbol_printed = true;
    sgr8_emitted = false;
    modifier_state_updated = true;
    cleared_by_final_reset = true }

(* diff_buffers interactions (custom_terminal.rs):
   - cell equality includes modifier, so a HIDDEN toggle
     alone produces a Put;
   - the clear-tail scan treats modifier != empty as
     nonblank, so a blank HIDDEN cell extends
     last_nonblank_column and blocks ClearToEnd;
   - visible_on_blank (REVERSED/UNDERLINED/SLOW_BLINK/
     RAPID_BLINK/CROSSED_OUT) excludes HIDDEN, so a
     HIDDEN blank does not count as visible style for
     wide-glyph exposure repaint. *)
let visible_on_blank =
  B.mod_reversed lor B.mod_underlined lor B.mod_slow_blink
  lor B.mod_rapid_blink lor B.mod_crossed_out

let hidden_is_visible_on_blank = visible_on_blank land mod_hidden <> 0

let blank_cell_is_nonblank (cell : B.cell) =
  cell.B.symbol <> " " || cell.B.bg <> B.Reset || cell.B.modifier <> 0

let has_visible_style (cell : B.cell) =
  cell.B.bg <> B.Reset || cell.B.modifier land visible_on_blank <> 0

(* Modifier algebra as ratatui Style patching observes
   it: add_modifier/sub_modifier are bit set/clear;
   HIDDEN participates in equality and in
   intersects/contains exactly like every other bit --
   only painting ignores it. *)
let add_modifier modifier bits = modifier lor bits
let sub_modifier modifier bits = modifier land lnot bits
let contains modifier bits = modifier land bits = bits
let intersects modifier bits = modifier land bits <> 0

(* Registry entry shape for the one unobservable: if a
   future upstream change sets HIDDEN, painting changes
   only when ModifierDiff gains an arm; until then the
   correct transcription is the absence above. *)
let hidden_registry =
  [ ("upstream setters", "none in tree at 52baeae");
    ("ModifierDiff removed arm", "absent (no NoHidden)");
    ("ModifierDiff added arm", "absent (no Hidden)");
    ("crossterm alphabet", "Attribute::Hidden SGR 8, NoHidden SGR 28");
    ("observable today",
     "cell equality, clear-tail nonblank, tracked modifier state") ]
