(* Live TUI本体, round 14: tui.rs (2,023 lines upstream)
   as an executable value-level state machine.

   Earlier rounds transcribed the frame plan (paint_exec),
   the Terminal value (custom_terminal_paint), sync wrapping
   (frame_sync) and the root wiring boundary (root_engine_pipeline).
   This module transcribes the Tui object itself: init /
   set_modes / restore_common ordering with first-error
   precedence, owned-screen and mouse-capture policy,
   notification gating, pending-history batching and the
   deferred-clear slot, enter/leave alternate screen,
   draw / draw_with_resize_reflow step order, the pending
   viewport cursor heuristic, pet image draws, shortcut
   HUD dismissal, panic recovery, input discard, and the
   with_restored external-program handoff.  Effects are
   named steps in order; the integrator executes them
   through mini/mini_live + tui_notty.  No IO here.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live own the live loop and
   scrollback/footer model, tui_notty the paint/event
   engine, tui_input the editor, permission.ml the hybrid
   Once/Always/Reject popup.  ococ has no alternate-screen
   ownership, deferred replay clear, or handoff protocol;
   those state machines are codex surface, new-written.
   Estimate: 0 lines moved. *)

(* ---- vocabulary ---- *)

type rect = { x : int; y : int; w : int; h : int }
type size = { sw : int; sh : int }

let rect_bottom r = r.y + r.h
let rect_is_empty r = r.w = 0 || r.h = 0
let rect_contains r (cx, cy) =
  cx >= r.x && cx < r.x + r.w && cy >= r.y && cy < rect_bottom r

type notification_condition = Unfocused | Always

(* should_emit_notification: Unfocused suppresses exactly
   when focused; Always never suppresses.  Focus starts
   true (AtomicBool::new(true) in Tui::new). *)
let should_emit_notification cond ~terminal_focused =
  match cond with Unfocused -> not terminal_focused | Always -> true

type mouse_capture = Inherit | Enabled | Disabled

(* MouseCapture::captures_mouse: Inherit follows owned
   screen, Enabled/Disabled are absolute.  Default Inherit. *)
let captures_mouse mc ~owned_screen =
  match mc with Inherit -> owned_screen | Enabled -> true | Disabled -> false

type terminal_handoff = Restore | Keep_screen | Picker
type raw_mode_restore = Drain_and_disable | Disable | Keep
type keyboard_restore = Pop_stack | Reset_after_exit
type deferred_clear = Thread_switch | Replay

type tui_event_kind =
  | Key
  | Paste
  | Mouse
  | Resize
  | Draw
  | Resume
  | Focus_gained
  | Focus_lost

(* TuiEvent variant order upstream: Key, Paste, Mouse,
   Resize, Draw, Resume, FocusGained, FocusLost.  Resize
   is separate from Draw so feature-gated pre-render logic
   can run; Resume is the first repaint after suspension
   and refreshes geometry because resize events are not
   delivered while suspended. *)
let tui_event_order =
  [ Key; Paste; Mouse; Resize; Draw; Resume; Focus_gained; Focus_lost ]

(* Alternate scroll DECSET 1007 alphabet. *)
let enable_alternate_scroll = "\x1b[?1007h"
let disable_alternate_scroll = "\x1b[?1007l"

(* FULLSCREEN_VIRTUAL_IMAGE_BASE: 0 = scrollback mode or
   no Kitty passthrough; the getter is NonZeroU32, so 0
   reads back as None, never Some 0. *)
let fullscreen_virtual_image_base stored =
  if stored = 0 then None else Some stored

(* ---- set_modes / restore_common ---- *)

type mode_step =
  | Ensure_virtual_terminal_processing
  | Enable_bracketed_paste
  | Enable_raw_mode
  | Windows_set_input_record_mode
  | Enable_keyboard_enhancement
  | Enable_focus_change
  | Disable_focus_change
  | Disable_bracketed_paste
  | Drain_exit_reports
  | Flush_terminal_input_buffer
  | Disable_raw_mode
  | Reset_cursor_style_if_styled
  | Show_cursor
  | Alt_screen_release_input
  | Alt_screen_restore
  | Disable_modify_other_keys
  | Windows_restore_input_mode
  | Terminal_stderr_finish
  | Clear_terminal_program_status

(* set_modes order: VT processing, bracketed paste, raw
   mode, (windows input record mode), keyboard enhancement
   (failure tolerated: legacy consoles), focus change
   (enabled off-windows, disabled on windows, result
   ignored either way).  Returns SessionCapabilities. *)
let set_modes_plan ~windows =
  [ Ensure_virtual_terminal_processing; Enable_bracketed_paste; Enable_raw_mode ]
  @ (if windows then [ Windows_set_input_record_mode ] else [])
  @ [ Enable_keyboard_enhancement ]
  @ [ if windows then Disable_focus_change else Enable_focus_change ]

(* restore_common: first error wins (get_or_insert), every
   step still runs.  KeepScreen while the alternate screen
   is active only releases input + disables modify-other-
   keys; every other combination restores the screen.
   DrainAndDisable waits for exit reports (debug-logged,
   never the returned error) then tcflushes stdin; Keep
   skips disable_raw_mode.  Cursor style reset only when
   STDOUT_CURSOR_STYLED, Show is unconditional. *)
let restore_common_plan ~raw ~handoff ~alt_active =
  let screen =
    match handoff with
    | Keep_screen when alt_active ->
        [ Alt_screen_release_input; Disable_modify_other_keys ]
    | Restore | Keep_screen | Picker -> [ Alt_screen_restore ]
  in
  let drain =
    match raw with
    | Drain_and_disable -> [ Drain_exit_reports; Flush_terminal_input_buffer ]
    | Disable | Keep -> []
  in
  let raw_step = match raw with Keep -> [] | _ -> [ Disable_raw_mode ] in
  Ensure_virtual_terminal_processing :: screen
  @ [ Disable_bracketed_paste; Disable_focus_change ]
  @ drain @ raw_step
  @ [ Reset_cursor_style_if_styled; Show_cursor ]

(* The three public restores are parameterisations:
   restore = Disable/PopStack/Restore;
   restore_keep_raw = Keep/PopStack/handoff;
   restore_after_exit = ResetAfterExit (stronger keyboard
   reset so the parent shell recovers even if the pop was
   missed) plus windows input-mode restore, stderr finish
   and program-status clear, first error still winning. *)
let restore_plan ~alt_active =
  restore_common_plan ~raw:Disable ~handoff:Restore ~alt_active

let restore_keep_raw_plan handoff ~alt_active =
  restore_common_plan ~raw:Keep ~handoff ~alt_active

type exit_events = No_events | Events | Events_while_panicking

(* restore_after_exit_with_events raw-mode choice: no
   broker -> Disable; broker + panicking -> flush only
   (panic hook already restored modes; do not lock the
   reader) then Disable; broker -> pause events first,
   then DrainAndDisable. *)
let exit_raw_mode = function
  | No_events -> (Disable, [])
  | Events_while_panicking -> (Disable, [ Flush_terminal_input_buffer ])
  | Events -> (Drain_and_disable, [])

let restore_after_exit_plan ev ~windows ~alt_active =
  let raw, pre = exit_raw_mode ev in
  pre
  @ restore_common_plan ~raw ~handoff:Restore ~alt_active
  @ (if windows then [ Windows_restore_input_mode ] else [])
  @ [ Terminal_stderr_finish; Clear_terminal_program_status ]

(* reapply_raw_mode_after_resume: disable then enable, so
   crossterm's cached state cannot claim raw mode the
   shell already handed back canonical.  First failure
   short-circuits (the enable never runs). *)
let reapply_raw_mode_plan = [ Disable_raw_mode; Enable_raw_mode ]

(* Panic hook: restore_after_exit ignoring errors, then
   the previous hook.  Installed inside init after
   set_modes, chaining whatever hook existed. *)
let panic_hook_plan ~alt_active =
  restore_after_exit_plan No_events ~windows:false ~alt_active

(* ---- init ---- *)

type init_outcome =
  | Init_error of string
  | Initialized of {
      enhanced_keys_supported : bool;
      prefer_inline_screen : bool;
      probed_kitty_graphics : bool option;
      cursor : int * int;
    }

(* init gates, in order: stdin terminal, stdout terminal
   (verbatim errors), STDOUT_CURSOR_STYLED cleared,
   initialization guard armed, set_modes, panic hook,
   (windows framed-paste negotiation), startup probe
   (keyboard probe skipped when enhancement disabled;
   probe failure is a warning + default probe, never an
   init error), alternate-scroll flag from probe or
   false, default colours, cursor from probe or origin
   with warning, enhanced keys from probe or false,
   terminal construction (the one fallible step after
   set_modes; guard restores on error), bidi layout +
   ambiguous width + virtual image base applied, stderr
   guard installed, guard disarmed.  Windows defers OSC
   colour queries until protected startup completes and
   forces prefer_inline_screen=false, kitty=None. *)
let init_plan ~stdin_terminal ~stdout_terminal =
  if not stdin_terminal then Error "stdin is not a terminal"
  else if not stdout_terminal then Error "stdout is not a terminal"
  else
    Ok
      [ "clear STDOUT_CURSOR_STYLED";
        "arm TerminalInitializationGuard";
        "set_modes";
        "set_panic_hook";
        "startup probe (failure = default probe)";
        "alternate_scroll_enabled := probe or false";
        "set_default_colors(probe)";
        "cursor := probe or origin";
        "CustomTerminal::with_options_and_cursor_position";
        "bidi_layout / ambiguous_width / virtual_image_base";
        "TerminalStderrGuard::install";
        "disarm guard" ]

let init_cursor = function Some pos -> pos | None -> (0, 0)
let init_enhanced_keys = function Some b -> b | None -> false
let init_prefer_inline ~windows = function
  | Some b when not windows -> b
  | _ -> false

let init_kitty ~windows ~probe_kitty_graphics ~kitty_graphics =
  if windows || not probe_kitty_graphics then None else Some kitty_graphics

(* ---- Tui state ---- *)

type pending_batch = {
  lines : string list;
  wrap_policy : string; (* HistoryLineWrapPolicy spelling *)
  finalized_stream : bool;
}

type tui = {
  alt_screen_enabled : bool;
  owned_screen : bool;
  alt_screen_active : bool;
  mouse_capture : mouse_capture;
  terminal_focused : bool;
  enhanced_keys_supported : bool;
  shortcut_guide_reports_modifier_keys : bool;
  prefer_inline_screen : bool;
  probed_kitty_graphics : bool option;
  notification_condition : notification_condition;
  has_notification_backend : bool;
  pending : pending_batch list;
  clear_on_draw : deferred_clear option;
  alt_saved_viewport : rect option;
  viewport : rect;
  last_known_screen_size : size;
  virtual_image_base : int option;
  fullscreen_base : int;
  primary_selection : bool;
  shortcut_hud_area : rect option;
  ambient_pet_default : bool;
  ambient_pet_sixel : bool;
  preview_pet_sixel : bool;
}

(* Tui::new defaults: draw broadcast capacity 1, focus
   true, alt enabled true, owned false, mouse Inherit,
   notification backend from default method + default
   condition, desktop semaphore 1 permit, uses_stdout. *)
let new_tui ~enhanced_keys_supported ~viewport ~screen =
  { alt_screen_enabled = true;
    owned_screen = false;
    alt_screen_active = false;
    mouse_capture = Inherit;
    terminal_focused = true;
    enhanced_keys_supported;
    shortcut_guide_reports_modifier_keys = false;
    prefer_inline_screen = false;
    probed_kitty_graphics = None;
    notification_condition = Unfocused;
    has_notification_backend = true;
    pending = [];
    clear_on_draw = None;
    alt_saved_viewport = None;
    viewport;
    last_known_screen_size = screen;
    virtual_image_base = None;
    fullscreen_base = 0;
    primary_selection = false;
    shortcut_hud_area = None;
    ambient_pet_default = true;
    ambient_pet_sixel = false;
    preview_pet_sixel = false }

let draw_broadcast_capacity = 1
let desktop_worker_permits = 1

(* record_owned_screen also publishes the fullscreen
   virtual image base: owned -> terminal base or 0,
   not owned -> 0. *)
let record_owned_screen t owned =
  { t with
    owned_screen = owned;
    fullscreen_base =
      (if owned then Option.value t.virtual_image_base ~default:0 else 0) }

(* set_alt_screen_enabled(false) first releases owned
   screen (error ignored), then records the flag. *)
let set_alt_screen_enabled t enabled =
  let t = if (not enabled) && t.owned_screen then record_owned_screen t false else t in
  { t with alt_screen_enabled = enabled }

type owned_transition =
  | Owned_noop
  | Owned_deferred_frame (* prepare: record + schedule *)
  | Owned_configure_input (* already alt: capture mouse *)
  | Owned_enter_alt
  | Owned_leave_for_handoff

(* prepare_owned_screen defers a fresh fullscreen launch
   until its first synchronized frame: owned + alt
   enabled + not yet active records ownership and
   schedules a frame without entering.  Every other case
   is set_owned_screen. *)
let prepare_owned_screen t owned =
  if owned && t.alt_screen_enabled && not t.alt_screen_active then
    (record_owned_screen t true, Owned_deferred_frame)
  else (t, Owned_noop (* caller runs set_owned_screen *))

(* set_owned_screen: ownership is masked by
   alt_screen_enabled; same-state is Ok.  Turning owned
   on while alt is already active only reconfigures
   input (capture mouse); otherwise enter.  Turning off
   leaves for handoff even though owned.  On transition
   error ownership is re-recorded from actual alt-active
   state and the viewport invalidated.  Success records
   ownership and schedules a frame. *)
let set_owned_screen_plan t owned =
  let owned = owned && t.alt_screen_enabled in
  if t.owned_screen = owned then Owned_noop
  else if owned then
    if t.alt_screen_active then Owned_configure_input else Owned_enter_alt
  else Owned_leave_for_handoff

let set_owned_screen_error t ~alt_active_after =
  record_owned_screen t alt_active_after

(* transcript_mode resolves (owned, alt_enabled); owned
   screen query goes through it, so disabling alt makes
   is_owned_screen false even before the flag clears. *)
let is_owned_screen t = t.owned_screen && t.alt_screen_enabled

(* set_mouse_capture: applied immediately only when alt
   enabled AND active; otherwise just retained (policy
   survives editor/suspend/panic handoffs). *)
let set_mouse_capture t mc =
  ( { t with mouse_capture = mc },
    t.alt_screen_enabled && t.alt_screen_active )

(* refresh_mouse_policy: only while alt active and the
   size monitor reports a policy; a fresh Disabled policy
   schedules a frame first (stationary drag gets a chance
   to end without button release), then policy is set and
   the retained capture request re-applied. *)
let refresh_mouse_policy t ~monitor_policy ~current_policy =
  if not t.alt_screen_active then []
  else
    match monitor_policy with
    | None -> []
    | Some p ->
        (if p = Disabled && p <> current_policy then [ "schedule_frame" ] else [])
        @ [ "set_mouse_policy"; "set_mouse_capture(retained)" ]

(* mouse_capture_disabled (free fn): alt active AND its
   policy is Disabled. *)
let mouse_capture_disabled t ~alt_policy =
  t.alt_screen_active && alt_policy = Disabled

(* Shortcut-guide modifier reporting: gated on enhanced
   keys support; unchanged is a no-op; a partial enable
   write may have taken effect, so enabling records true
   even on error, disabling records only on success. *)
let set_shortcut_guide t ~enabled ~supports_modifier_reporting ~write_ok =
  let enabled = enabled && supports_modifier_reporting in
  if enabled = t.shortcut_guide_reports_modifier_keys then t
  else if enabled || write_ok then
    { t with shortcut_guide_reports_modifier_keys = enabled }
  else t

(* pause_events also drops link hover; resume is the
   plain inverse. *)
let pause_events_plan = [ "link_hover.mouse := None"; "event_broker.pause_events" ]
let resume_events_plan = [ "event_broker.resume_events" ]

(* ---- notify ---- *)

type notify_outcome =
  | Notify_suppressed (* condition gate *)
  | Notify_no_backend
  | Notify_posted
  | Notify_failed_backend_disabled

(* notify: condition gate first, missing backend second,
   backend error disables future notifications (backend
   dropped) and returns false.  True only on post. *)
let notify t ~backend_result =
  if not (should_emit_notification t.notification_condition
            ~terminal_focused:t.terminal_focused)
  then (t, Notify_suppressed)
  else if not t.has_notification_backend then (t, Notify_no_backend)
  else
    match backend_result with
    | Ok () -> (t, Notify_posted)
    | Error _ ->
        ({ t with has_notification_backend = false },
         Notify_failed_backend_disabled)

(* ---- pending history / deferred clear ---- *)

(* insert_history_hyperlink_lines: empty is a no-op (no
   frame scheduled); merges into the last batch iff wrap
   policies match (finalized flag of that batch is kept),
   else pushes a fresh unfinalized batch; always schedules
   a frame when lines were queued. *)
let insert_history t ~lines ~wrap_policy =
  if lines = [] then (t, false)
  else
    let pending =
      match List.rev t.pending with
      | last :: rest when last.wrap_policy = wrap_policy ->
          List.rev ({ last with lines = last.lines @ lines } :: rest)
      | _ ->
          t.pending @ [ { lines; wrap_policy; finalized_stream = false } ]
    in
    ({ t with pending }, true)

let mark_pending_history_finalized t =
  match List.rev t.pending with
  | [] -> t
  | last :: rest ->
      { t with pending = List.rev ({ last with finalized_stream = true } :: rest) }

let has_pending_finalized_stream t =
  List.exists (fun b -> b.finalized_stream) t.pending

let has_deferred_replay_clear t = t.clear_on_draw = Some Replay
let has_deferred_thread_switch_clear t = t.clear_on_draw = Some Thread_switch

(* clear_pending_history_lines also cancels a deferred
   Replay clear, but not a ThreadSwitch clear. *)
let clear_pending_history_lines t =
  { t with
    pending = [];
    clear_on_draw =
      (if has_deferred_replay_clear t then None else t.clear_on_draw) }

(* defer_thread_switch_clear overwrites whatever was
   deferred; queue_history_replay replaces queued inserts,
   sets Replay only when no ThreadSwitch clear is pending
   (thread-switch wins), and an empty replay still clears
   (insert of empty lines schedules nothing, but the
   deferred clear rides the next draw). *)
let defer_thread_switch_clear t = { t with clear_on_draw = Some Thread_switch }

let queue_history_replay t ~lines ~wrap_policy =
  let t = { t with pending = [] } in
  let t =
    if has_deferred_thread_switch_clear t then t
    else { t with clear_on_draw = Some Replay }
  in
  fst (insert_history t ~lines ~wrap_policy)

(* clear_for_replay: alt active clears visible screen,
   inline clears scrollback + visible (ANSI), then the
   viewport y is pulled to 0 if it was below. *)
let clear_for_replay_plan t =
  (if t.alt_screen_active then [ "clear_visible_screen" ]
   else [ "clear_scrollback_and_visible_screen_ansi" ])
  @ (if t.viewport.y > 0 then [ "viewport.y := 0" ] else [])

(* clear_for_thread_switch: deferred slot cleared first,
   leave alt if active, then owned clears the terminal,
   inline replays-clear. *)
let clear_for_thread_switch_plan t =
  (if t.alt_screen_active then [ "leave_alt_screen" ] else [])
  @ if is_owned_screen t then [ "terminal.clear" ]
    else clear_for_replay_plan t

(* apply_deferred_clear takes the slot (second call is a
   no-op Ok). *)
let apply_deferred_clear t =
  match t.clear_on_draw with
  | None -> (t, [])
  | Some Thread_switch ->
      ({ t with clear_on_draw = None }, clear_for_thread_switch_plan t)
  | Some Replay -> ({ t with clear_on_draw = None }, clear_for_replay_plan t)

(* flush_history_before_draw wraps in sync_update only
   when a replay clear is deferred (clear + flush atomic);
   plain flush is unwrapped. *)
let flush_history_before_draw_plan t =
  if has_deferred_replay_clear t then
    [ "sync_update(apply_deferred_clear; flush_pending)" ]
  else [ "flush_pending" ]

(* flush_pending_history_lines per batch: mode from
   scrollback strategy + wrap policy; viewport preserved
   only for Standard mode, top > 1 (DEC scroll region
   needs >= 2 history rows), bottom-aligned, screen size
   unchanged, no virtual image base.  Any retained image
   that would not survive (not preserved, not
   survives_history_insertion, or not fully inside the
   viewport) clears all frame images first.  The batch is
   dequeued BEFORE insertion so an IO error mid-batch
   cannot duplicate its prefix on retry. *)
let history_preserves_viewport ~standard ~viewport ~screen ~last_known
    ~virtual_image_base =
  standard && viewport.y > 1 && rect_bottom viewport = screen.sh
  && screen = last_known && virtual_image_base = None

let history_clears_images ~preserves ~placements =
  List.exists
    (fun (survives, inside_viewport) ->
      (not preserves) || not survives || not inside_viewport)
    placements

let flush_batch_order =
  [ "mode := scrollback.history_insertion_mode(wrap_policy)";
    "maybe clear_frame_images";
    "dequeue batch";
    "insert_history_hyperlink_lines_with_mode_and_wrap_policy" ]

(* ---- alternate screen ---- *)

(* enter_alt_screen: already active is Ok.  Pending
   history flushes first (it belongs to the inline
   transcript) even when alt is disabled -- the disabled
   check comes after the flush.  Then shortcut-guide
   reporting off, frame images cleared, cursor state
   invalidated; owned hides cursor and clears before
   entering.  Alt-active flag is re-read from the global
   after enter (partial entry is observable); if still
   inactive the enter result returns as-is.  Owned hides
   cursor again on the new screen.  Size success saves
   the inline viewport, resizes, viewport := full screen;
   owned + sixel pet area clears visible screen and
   forgets both sixel areas, else a best-effort clear. *)
let enter_alt_screen_plan t ~size_ok =
  if t.alt_screen_active then []
  else
    [ "flush_history_before_draw" ]
    @ if not t.alt_screen_enabled then []
      else
        [ "set_shortcut_guide_keyboard_mode(false)";
          "clear_frame_images";
          "invalidate_cursor_state" ]
        @ (if t.owned_screen then [ "hide_cursor"; "clear" ] else [])
        @ [ "ALTERNATE_SCREEN.enter(captures_mouse(owned))";
            "size_monitor.reset_mouse";
            "alt_screen_active := ALTERNATE_SCREEN.is_active()" ]
        @ (if t.owned_screen then [ "hide_cursor" ] else [])
        @ if size_ok then
            [ "alt_saved_viewport := viewport"; "resize(size)";
              "viewport := (0,0,size)" ]
            @ if
                is_owned_screen t
                && (t.ambient_pet_sixel || t.preview_pet_sixel)
              then
                [ "clear_visible_screen"; "forget_sixel_area(ambient)";
                  "forget_sixel_area(preview)" ]
              else [ "clear (best effort)" ]
          else []

(* leave_alt_screen: mouse capture reset to Inherit
   first; owned screen is retained (invalidate viewport,
   return the input result); otherwise leave for handoff
   and combine errors input-first. *)
let leave_alt_screen_plan t =
  [ "set_mouse_capture(Inherit)" ]
  @ if is_owned_screen t then [ "invalidate_viewport" ]
    else [ "leave_alt_screen_for_handoff" ]

(* leave_alt_screen_for_handoff: disabled or inactive is
   Ok; guide reporting off, images cleared, leave; if
   the global still reports active, return immediately
   (viewport/flag untouched).  Else invalidate cursor,
   restore saved viewport (taken), invalidate viewport
   (main screen is not the diff baseline), flag false. *)
let leave_for_handoff_plan t =
  if (not t.alt_screen_enabled) || not t.alt_screen_active then []
  else
    [ "set_shortcut_guide_keyboard_mode(false)"; "clear_frame_images";
      "ALTERNATE_SCREEN.leave"; "if still active: return";
      "invalidate_cursor_state" ]
    @ (match t.alt_saved_viewport with
       | Some _ -> [ "viewport := alt_saved_viewport.take()" ]
       | None -> [])
    @ [ "invalidate_viewport"; "alt_screen_active := false" ]

(* ---- viewport geometry ---- *)

(* clear_for_viewport_change: clear from the new viewport
   top when the old viewport is empty (first change, so
   stale shell cells do not show through), else from the
   old viewport top. *)
let clear_for_viewport_change ~old ~new_area =
  if rect_is_empty old then (new_area.x, new_area.y) else (old.x, old.y)

(* pending_viewport_area heuristic: only on size change
   with a successful cursor query, and only when the
   cursor row moved; viewport shifts by the row delta
   (x offset always 0). *)
let pending_viewport_area ~screen ~last_known ~cursor ~last_cursor ~viewport =
  if screen <> last_known && snd cursor <> snd last_cursor then
    Some { viewport with y = viewport.y + (snd cursor - snd last_cursor) }
  else None

(* update_inline_viewport_for_resize_reflow: height
   clamped to screen, width = screen width.  Overflow
   scrolls up via grow_viewport only when the terminal
   did not shrink (reflow rebuilds rows itself; scrolling
   on shrink would replay into the wrong row), then
   bottom-aligns.  Growth with a previously bottom-aligned
   viewport re-bottom-aligns.  Any area change clears
   from min(old,new) top and needs full repaint. *)
let update_inline_viewport_reflow ~viewport ~height ~screen ~last_known =
  let shrank = screen.sh < last_known.sh in
  let grew = screen.sh > last_known.sh in
  let was_bottom = rect_bottom viewport = last_known.sh in
  let area = { viewport with h = min height screen.sh; w = screen.sw } in
  let grow_step, area =
    if rect_bottom area > screen.sh then
      ( (if shrank then [] else [ "scrollback.grow_viewport" ]),
        { area with y = screen.sh - area.h } )
    else if grew && was_bottom then ([], { area with y = screen.sh - area.h })
    else ([], area)
  in
  let changed = area <> viewport in
  ( area,
    grow_step
    @ (if changed then [ "set_viewport_area"; "clear_after_position(0,min_y)" ]
       else []),
    changed )

(* ---- draw ---- *)

(* draw step order: refresh mouse policy, take event
   screen size, prepare resume action (unix), sixel-clear
   decision (owned + size changed + sixel area) which
   suppresses pending_viewport_area, VT processing, then
   ONE sync_update: apply resume, deferred clear (drops
   pending viewport), owned-but-inactive enters alt
   (drops pending viewport), pending viewport applied +
   clear, area height/width clamp, grow scroll on
   overflow, sixel clear + forget areas OR viewport-
   change clear, set viewport, flush pending history,
   suspend cursor-y update, draw_with_size with shortcut
   HUD painted after the caller's frame.  Errors inside
   the sync closure propagate through both layers. *)
let draw_plan t ~screen ~height:_ =
  let clear_sixel =
    is_owned_screen t && screen <> t.last_known_screen_size
    && (t.ambient_pet_sixel || t.preview_pet_sixel)
  in
  [ "refresh_mouse_policy"; "take_event_screen_size"; "prepare_resume_action" ]
  @ (if clear_sixel then [] else [ "pending_viewport_area(screen)" ])
  @ [ "ensure_virtual_terminal_processing"; "sync_update {" ]
  @ [ "apply prepared resume"; "apply_deferred_clear (drop pending viewport)" ]
  @ (if t.owned_screen && not t.alt_screen_active then
       [ "enter_alt_screen (drop pending viewport)" ]
     else [])
  @ [ "apply pending viewport + clear";
      "area.height := min(height, screen.height); area.width := screen.width";
      "overflow: grow_viewport + bottom-align" ]
  @ (if clear_sixel then
       [ "clear_visible_screen"; "forget_sixel_area(ambient)";
         "forget_sixel_area(preview)" ]
     else [ "area changed: clear_for_viewport_change" ])
  @ [ "set_viewport_area if changed"; "flush_pending_history_lines";
      "suspend_context.set_cursor_y"; "draw_with_size(frame; paint HUD)";
      "}" ]

(* Suspend cursor-y: alt active uses the saved inline
   viewport bottom-1 (fallback current bottom-1), inline
   uses current bottom-1; saturating, so a 0-height
   viewport yields 0, never wraps. *)
let suspend_cursor_y t =
  let bottom r = max 0 (rect_bottom r - 1) in
  if t.alt_screen_active then
    match t.alt_saved_viewport with
    | Some saved -> bottom saved
    | None -> bottom t.viewport
  else bottom t.viewport

(* draw_with_resize_reflow differences from draw: caller
   geometry consumed directly (pending_draw_size cleared,
   no pending_viewport_area heuristic), deferred clear
   applied unconditionally, reflow viewport update,
   history-overlap check (pending lines + viewport top
   <= 1) forcing invalidate, HUD passed per-call. *)
let draw_reflow_plan t =
  [ "refresh_mouse_policy"; "screen_size.pending_draw_size := None";
    "prepare_resume_action"; "ensure_virtual_terminal_processing";
    "sync_update {"; "apply prepared resume"; "apply_deferred_clear" ]
  @ (if t.owned_screen && not t.alt_screen_active then [ "enter_alt_screen" ]
     else [])
  @ [ "update_inline_viewport_for_resize_reflow";
      "history_can_overlap := pending nonempty && viewport.top <= 1";
      "flush_pending_history_lines";
      "needs_full_repaint || overlap: invalidate_viewport";
      "suspend_context.set_cursor_y"; "draw_with_size(frame; paint HUD)";
      "}" ]

(* Pet image draws: ambient with no request and default
   state is a no-op (missing request must still clear a
   previously drawn image otherwise); preview has no such
   shortcut.  Both mark placeholders before sync_update;
   Terminal errors become the outer io error, Asset
   errors ride inside Ok.  clear_ambient_pet_image is
   NOT sync-wrapped. *)
let draw_ambient_pet_plan t ~has_request =
  if (not has_request) && t.ambient_pet_default then []
  else
    [ "ensure_virtual_terminal_processing"; "mark_pet_placeholders";
      "sync_update(render_ambient_pet_image)" ]

let draw_preview_pet_plan =
  [ "ensure_virtual_terminal_processing"; "mark_pet_placeholders";
    "sync_update(render_pet_picker_preview_image)" ]

let clear_ambient_pet_plan =
  [ "ensure_virtual_terminal_processing";
    "render_ambient_pet_image(None) (* unwrapped *)" ]

(* Drop for Tui clears the ambient pet image, debug-logs
   failure, nothing else. *)
let drop_plan = [ "clear_ambient_pet_image (debug on error)" ]

(* ---- shortcut HUD ---- *)

type hud_event =
  | Hud_paste
  | Hud_focus_lost
  | Hud_mouse_moved
  | Hud_mouse_down of (int * int)
  | Hud_mouse_other
  | Hud_other

(* dismiss_shortcut_on_input: Paste/FocusLost dismiss
   chords uncovered; mouse non-Moved dismisses only as
   covered when Down inside the HUD area (other kinds
   uncovered); Moved and everything else never dismiss.
   Covered is returned only when the matcher actually
   cancelled (which also schedules a frame). *)
let dismiss_shortcut_on_input t ev ~matcher_cancelled =
  let covered =
    match ev with
    | Hud_paste | Hud_focus_lost -> Some false
    | Hud_mouse_down pos ->
        Some
          (match t.shortcut_hud_area with
           | Some area -> rect_contains area pos
           | None -> false)
    | Hud_mouse_other -> Some false
    | Hud_mouse_moved | Hud_other -> None
  in
  match covered with
  | None -> (false, false)
  | Some c -> if matcher_cancelled then (c, true) else (false, false)

(* with_shortcut_hud swaps the HUD in for exactly one
   render and restores the previous one (pager may draw
   several times per event; only owner frames decorate). *)
let with_shortcut_hud_plan =
  [ "previous := replace(shortcut_hud)"; "render"; "shortcut_hud := previous" ]

(* ---- panic recovery / input discard ---- *)

(* recover_after_caught_panic: set_modes, take modifier-
   reporting flag, (windows pause/negotiate/resume),
   stderr guard recover, invalidate cursor; owned or
   non-Inherit mouse re-enters alt (flag forced false,
   saved viewport re-applied to clear only the inline
   viewport, hide cursor, enter, saved viewport kept);
   restore modifier reporting, invalidate viewport,
   schedule frame. *)
let recover_after_caught_panic_plan t =
  [ "set_modes"; "take shortcut_guide_reports_modifier_keys";
    "stderr_guard.recover_after_caught_panic"; "invalidate_cursor_state" ]
  @ (if is_owned_screen t || t.mouse_capture <> Inherit then
       [ "alt_screen_active := false" ]
       @ (match t.alt_saved_viewport with
          | Some _ -> [ "set_viewport_area(saved)" ]
          | None -> [])
       @ [ "hide_cursor"; "enter_alt_screen"; "keep alt_saved_viewport" ]
     else [])
  @ [ "set_shortcut_guide_keyboard_mode(taken)"; "invalidate_viewport";
      "schedule_frame" ]

(* discard before interactive screen: hover dropped,
   pause for drain, discard through crossterm (incomplete
   bracketed paste stays framed), resume, then the drain
   result propagates (resume happens even on error). *)
let discard_before_interactive_plan =
  [ "link_hover.mouse := None"; "pause_for_input_drain";
    "discard_pending_terminal_input"; "resume_events"; "return drain result" ]

type transition_drain = Drain_ok | Drain_timed_out | Drain_error

(* discard after thread transition: TimedOut stays paused
   and returns Pending (caller retries); other errors
   warn and continue; success/error both resume and
   schedule a zero-delay screen-size recheck (a batch can
   consume a resize). *)
let discard_after_transition = function
  | Drain_timed_out -> (false, [ "link_hover.mouse := None";
                                "pause_for_input_drain"; "drain_transition_input" ])
  | Drain_ok | Drain_error ->
      ( true,
        [ "link_hover.mouse := None"; "pause_for_input_drain";
          "drain_transition_input"; "resume_events";
          "schedule_screen_size_recheck(0)" ] )

(* probe_default_colors_after_protected_startup: unix
   enables the palette source only with enhanced keys +
   DA1 + a live palette mode; windows pauses, probes,
   resumes, schedules a frame. *)
let probe_colors_plan ~windows ~enhanced ~da1 ~live_palette =
  if windows then
    [ "pause_events"; "probe_windows_default_colors"; "resume_events";
      "schedule_frame" ]
  else if enhanced && da1 && live_palette then
    [ "enable_palette_source(frame_requester, mode)" ]
  else []

(* ---- with_restored handoff ---- *)

(* pause_for_handoff: windows Picker with pending input
   is WouldBlock before anything pauses (current screen
   retains input); hover dropped; broker pause failure
   resumes events and propagates. *)
let pause_for_handoff_plan ~windows ~handoff ~pending_windows_input =
  if windows && handoff = Picker && pending_windows_input then
    Error "WouldBlock"
  else
    Ok
      [ "link_hover.mouse := None"; "event_broker.pause_for_handoff";
        "on error: resume_events; propagate" ]

(* run_with_paused_input, the external-program protocol:
   guide reporting off; frame images cleared (warn only);
   KeepScreen on alt repaints the previous buffer inside
   one sync_update (leave, restore main keep-raw, enter,
   draw clipped previous frame, restore keep-screen;
   error precedence leave > main > enter > draw > input,
   and not-active-after-enter short-circuits to
   leave/main/enter); other handoffs leave if alt then
   restore keep-raw Restore.  Windows input mode restored
   once after screen transitions.  Restore/stderr/program
   -status failures warn, never abort.  After f: KeepScreen
   leaves alt again, stderr resume, unix raw-mode cache
   reset, set_modes (success clears the guide flag before
   re-applying the saved value), invalidate cursor,
   tcflush, windows framed-paste renegotiate, re-enter
   alt if it was active, guide reporting restored,
   program status + resume reporter invalidated, Picker
   discards pending input (the one fallible tail step)
   else resume events, zero-delay size recheck, return
   f's output unchanged. *)
let run_with_paused_input_plan t ~handoff =
  let was_alt = t.alt_screen_active in
  [ "set_shortcut_guide_keyboard_mode(false)"; "clear_frame_images (warn)" ]
  @ (if was_alt && handoff = Keep_screen then
       [ "sync_update { leave_for_handoff; restore_keep_raw(Restore); \
          enter_alt_screen; draw previous buffer clipped; \
          restore_keep_raw(KeepScreen) }" ]
     else
       (if was_alt then [ "leave_alt_screen_for_handoff (ignored)" ] else [])
       @ [ "restore_keep_raw(Restore)" ])
  @ [ "windows: restore_input_mode (warn)"; "terminal_stderr::pause (warn)";
      "clear_terminal_program_status (debug)"; "output := f()" ]
  @ (if was_alt && handoff = Keep_screen then
       [ "leave_alt_screen_for_handoff (ignored)" ]
     else [])
  @ [ "terminal_stderr::resume (warn)"; "unix: disable_raw_mode (warn)";
      "set_modes (warn; success clears guide flag)";
      "invalidate_cursor_state"; "flush_terminal_input_buffer";
      "windows: negotiate_framed_paste" ]
  @ (if was_alt then [ "enter_alt_screen (ignored)" ] else [])
  @ [ "set_shortcut_guide_keyboard_mode(saved)";
      "invalidate_terminal_program_status"; "terminal_resume.invalidate" ]
  @ (if handoff = Picker then [ "discard_pending_input_before_interactive_screen?" ]
     else [ "resume_events" ])
  @ [ "schedule_screen_size_recheck(0)"; "return output" ]

(* KeepScreen visible-frame draw area is the intersection
   of frame area and previous buffer area; cells copy
   verbatim. *)
let visible_frame_area ~frame ~previous =
  let x = max frame.x previous.x and y = max frame.y previous.y in
  let r = min (frame.x + frame.w) (previous.x + previous.w) in
  let b = min (rect_bottom frame) (rect_bottom previous) in
  { x; y; w = max 0 (r - x); h = max 0 (b - y) }

(* prompt_event_stream rewrites Key events through the
   base-layout shortcut fallback; other events pass
   through.  input_stream wires broker + draw subscription
   + focus flag (+ suspend context and alt flag on unix). *)
let prompt_event_rewrite = function Key -> "base_layout_shortcut fallback" | _ -> "identity"

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "tui-live-init-gate-order";
      source = "oracle pty";
      probe = "stdin tty, stdout pipe";
      pinned = "error stdout is not a terminal, no mode bytes emitted";
      alternative = "set_modes runs before the stdout check" };
    { id = "tui-live-enter-alt-disabled-flush";
      source = "upstream snapshot / VT100Backend";
      probe = "alt disabled, pending history, enter_alt_screen";
      pinned = "history flushed inline, screen unchanged";
      alternative = "disabled check first, history stays queued" };
    { id = "tui-live-replay-vs-thread-switch";
      source = "upstream unit test";
      probe = "defer thread switch, then queue replay";
      pinned = "clear stays ThreadSwitch, replay lines queued";
      alternative = "Replay overwrites ThreadSwitch" };
    { id = "tui-live-draw-sixel-suppresses-pending";
      source = "oracle pty";
      probe = "owned, sixel pet, resize draw";
      pinned = "no cursor query, visible clear, areas forgotten";
      alternative = "pending viewport heuristic still queries cursor" };
    { id = "tui-live-handoff-keepscreen-frame";
      source = "oracle pty";
      probe = "KeepScreen editor handoff on alt screen";
      pinned = "previous frame repainted inside one sync update";
      alternative = "blank alt screen during editor" };
    { id = "tui-live-notify-backend-drop";
      source = "upstream unit test";
      probe = "backend notify errors once";
      pinned = "returns false, later notifies are no-backend";
      alternative = "backend retained and retried" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)
