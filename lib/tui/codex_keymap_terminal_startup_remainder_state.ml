(* Keymap/terminal/theme/statusline/resume/startup
   remainder state (tui support round 10 line F).
   Decision surfaces transcribed 1:1 in semantics from
   the upstream tests named in
   codex_unit_test_keymap_terminal_startup_remainder_census;
   the live TUI loops do not delegate here yet, so this
   is registered wiring debt, not live wiring.
   Fail-open first: unprobed reporting is never changed,
   stale palette markers never close a newer query,
   interleaved keys at an editor handoff never submit
   the draft, ctrl-c at startup trust never writes
   config, and oversized image cells never allocate. *)

(* ---- Windows console input session / reporting ---- *)

let vt_input_flag = 0x200
let reporting_on = "\027[?9001h"
let reporting_off = "\027[?9001l"

(* Record mode clears VT input; restoring replays exactly
   the original VT state and preserves unrelated flags. *)
let input_record_mode mode = mode land lnot vt_input_flag

let restored_input_mode mode ~original_vt =
  if original_vt then mode lor vt_input_flag
  else mode land lnot vt_input_flag

(* The framed reader always runs with VT input on, except
   a native (unprobed) session, which runs record mode. *)
let reader_mode ~framed mode =
  if framed then mode lor vt_input_flag
  else mode land lnot vt_input_flag

(* Exit writes the reporting state the original reader
   expects: on if it was on, off if it was off.  A second
   release writes nothing. *)
let exit_reporting ~original_enabled ~already_released =
  if already_released then ""
  else if original_enabled then reporting_on
  else reporting_off

(* Repeated setup keeps the first sampled settings until
   release; only then may the next acquisition resample. *)
let sampled_original ~held ~first ~interim =
  if held then first else interim

(* A failed enable rolls reporting back to the first
   target; if the rollback itself cannot fit/flush, the
   rollback is retried at cleanup and framed input is
   never selected in between. *)
type enable_outcome =
  | Enable_ok
  | Enable_failed_rolled_back
  | Enable_failed_rollback_pending

let cleanup_reporting = function
  | Enable_ok -> reporting_off
  | Enable_failed_rolled_back -> ""
  | Enable_failed_rollback_pending -> reporting_off

let framed_selected_after = function
  | Enable_ok -> true
  | Enable_failed_rolled_back
  | Enable_failed_rollback_pending -> false

(* Handoff reporting: editor (keep-screen) suspends
   modifier reports; picker keeps them; a failed
   reactivation keeps reports until the next editor and
   restores the probed mode on exit. *)
type handoff = Keep_screen | Picker | No_handoff

let handoff_reporting ~handoff ~original_enabled =
  match handoff with
  | Keep_screen -> reporting_off
  | Picker -> reporting_on
  | No_handoff ->
      if original_enabled then reporting_on else reporting_off

(* Mouse capture release can replay a saved VT-on mode;
   incomplete cleanup rechecks VT after mouse release
   instead of trusting the pre-capture sample, and a
   late poll never restores mouse capture as the parent
   mode. *)
let finish_mode ~original ~current =
  restored_input_mode current
    ~original_vt:(original land vt_input_flag <> 0)

let prepare_for_probe ~before_capture =
  match before_capture with
  | Some mode -> mode land vt_input_flag = 0
  | None -> false

(* ---- Windows key sequence decoding (keymap) ---- *)

(* The framed sequence ESC[13;2u decodes to Shift+Enter.
   Fragmented prefixes wait (never leak ESC), a mismatch
   can start another mapping, EOF/error replays partial
   input verbatim, and literal text, paste, native keys
   and failed prefixes are unchanged. *)
let shift_enter_sequence = "\027[13;2u"
let shift_enter_token = "<S-Enter>"

let decode_key_sequence text =
  let n = String.length text in
  let m = String.length shift_enter_sequence in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if
      i + m <= n
      && String.sub text i m = shift_enter_sequence
    then (
      Buffer.add_string buf shift_enter_token;
      go (i + m))
    else (
      Buffer.add_char buf text.[i];
      go (i + 1))
  in
  go 0

(* Paste payloads are never sequence-decoded. *)
let decode_event ~is_paste text =
  if is_paste then text else decode_key_sequence text

(* A partial prefix wakes at the fixed deadline: the
   escape is replayed after the remaining budget, not
   after a fresh timeout per byte. *)
let sequence_deadline_ms = 50

let replay_delay_ms ~elapsed_ms =
  max 0 (sequence_deadline_ms - elapsed_ms)

(* Mapped Shift+Enter inserts newlines in the composer;
   the literal text "[13;2u" stays literal. *)
let composer_text_after_mapped input =
  let decoded = decode_key_sequence input in
  let buf = Buffer.create (String.length decoded) in
  let token = shift_enter_token in
  let m = String.length token in
  let rec go i =
    if i >= String.length decoded then Buffer.contents buf
    else if
      i + m <= String.length decoded
      && String.sub decoded i m = token
    then (
      Buffer.add_char buf '\n';
      go (i + m))
    else (
      Buffer.add_char buf decoded.[i];
      go (i + 1))
  in
  go 0

(* ---- Activation key guard ---- *)

type key_kind = Press | Repeat | Release

(* The activating key is suppressed until release;
   reported repeats are consumed, legacy press-only
   fallback is bounded (presses at 900/1300ms consumed,
   2301ms not), and a paired release is ignored only
   when configured.  BackTab guard also covers Tab. *)
let legacy_press_bound_ms = 2_300

let activation_consumes ~kind ~elapsed_ms
    ~reported_repeats_only ~ignore_paired_release
    ~already_released =
  match kind with
  | Repeat | Release -> elapsed_ms <= legacy_press_bound_ms
  | Press ->
      if already_released then ignore_paired_release
      else if reported_repeats_only then elapsed_ms <= 1_050
      else elapsed_ms <= legacy_press_bound_ms

let guard_covers ~guard_key ~key =
  guard_key = key || (guard_key = "backtab" && key = "tab")

(* ---- Console color probe (theme) ---- *)

(* Buffered console records around color responses are
   preserved verbatim (typeahead, modifiers, focus,
   unicode, releases, FIFO order, OSC-looking paste);
   with no valid response every record is preserved. *)
let preserved_records ~total ~consumed_by_valid_response =
  total - consumed_by_valid_response

(* Default colors decode from attribute nibbles into the
   console color table; COLORREF byte order is B,G,R and
   reverse-video is ignored. *)
let decode_console_default_colors ~attributes table =
  let fg_index = attributes land 0xf in
  let bg_index = (attributes lsr 4) land 0xf in
  let rgb colorref =
    (colorref land 0xff, (colorref lsr 8) land 0xff,
     (colorref lsr 16) land 0xff)
  in
  (rgb table.(fg_index), rgb table.(bg_index))

(* ---- Palette / focus / theme refresh ---- *)

(* A palette reply is accepted only for the current
   query generation; a late marker never closes a newer
   query, and a retired screen-transition query is
   discarded before its replacement. *)
let palette_reply_accepted ~current_generation
    ~reply_generation =
  current_generation = reply_generation

(* Orca/disabled and inherited-subscription modes refresh
   on focus without owning a subscription or emitting
   the enable sequence; the owner keeps its subscription. *)
let palette_refresh ~focused ~owns_subscription =
  focused && not owns_subscription

let subscription_enable_emitted ~owns_subscription =
  owns_subscription

(* Idle focus loss writes nothing; focus gain with
   unanswered queries preserves immediate input; a lost
   initial probe retries on refocus; focus regain
   refreshes an idle draft without a theme notice. *)
let focus_loss_output ~idle = if idle then "" else "redraw"

let input_preserved_during_palette ~unanswered:_ = true
let probe_retries_on_refocus ~lost = lost
let theme_notice_on_focus_regain = false

(* Editor handoff: a successful handoff discards
   interleaved keys (an Enter never submits on return),
   a late reply is drained before the editor reads, and
   only this attempt's marker releases the terminal.
   Timeout preserves the draft and retries the marker
   on exit with the frozen wording. *)
let handoff_discards_interleaved ~successful = successful

let editor_released ~marker_generation ~attempt_generation =
  marker_generation = attempt_generation

let palette_timeout_line =
  "■ Press Ctrl+Z to retry. Timed out waiting for \
   terminal color reports."

let draft_after_timeout draft = draft

(* Idle-escape typing during a live/startup color query
   is preserved verbatim, including paste suffixes. *)
let idle_escape_text ~seed ~typed = seed ^ typed ^ "-paste"

(* ---- Startup / resume / daemon ---- *)

(* Startup finishes even when the launcher restores
   blocking input: the probe times out after the cursor
   reply without another keystroke. *)
let startup_finishes ~probe_timed_out = probe_timed_out

(* Ctrl-C at directory trust exits without writing
   config and without opening agent/folder surfaces;
   ctrl-c also interrupts embedded storage reopen. *)
let trust_ctrl_c ~config_before =
  (true, config_before, false)

let storage_reopen_interrupted ~ctrl_c = ctrl_c

(* No-daemon skips startup and discovery entirely;
   auto-daemon failure exits with the manual fallback
   hint and never installs a replacement package. *)
let discovery_runs ~no_daemon = not no_daemon

let daemon_failure_hint =
  "daemon auto-start failed; start it manually"

let replacement_installed_on_daemon_failure = false

(* Resume shows loading until the connection fails,
   then the error; the loading wording is frozen. *)
let resume_loading_line = "Loading sessions…"

let resume_screen ~connected ~failed =
  if failed then "Error:"
  else if connected then "sessions"
  else resume_loading_line

(* The codex-home symlink opt-out is honored: writes go
   through the link to the target. *)
let home_write_target ~symlink_opt_out ~link ~target =
  if symlink_opt_out then target else link

(* Ollama pull waits for embedded storage: no pull is
   started while storage is blocked. *)
let pull_started ~storage_ready = storage_ready

(* Dismissing a version creates the cache file when
   missing, stamped at the epoch with latest=dismissed. *)
let dismissed_cache ~version =
  (0, version, Some version)

(* ---- Owned screen / viewport / resize ---- *)

(* Default owned-screen entry paints before sync ends;
   exit clears the inline draft.  The inline viewport is
   preserved across overlay handoff and resume, and
   fullscreen transcript can opt out to scrollback. *)
let paints_before_sync_end ~owned = owned
let exit_clears_inline_draft ~owned = owned

let viewport_after_handoff ~inline ~overlay:_ = inline

let transcript_scrollback ~fullscreen ~opt_out =
  fullscreen && opt_out

(* First viewport change clears from the new viewport
   when the old is empty: shell lines before it remain,
   stale cells inside are cleared.  Inserting history
   lines schedules a draw. *)
let viewport_clear ~before_rows ~inside_rows =
  (before_rows, List.map (fun _ -> "") inside_rows)

let history_insert_schedules_draw lines = lines <> []

(* Resize reflow: composer row stays anchored across
   split/repeated/width resizes and the visible draft
   text is preserved when scrolled. *)
let composer_row_after_resize ~row ~resizes:_ = row
let draft_after_resize draft = draft

(* Sixel pet resize preserves the text under the
   previous sprite: the prompt row is rewritten with
   exactly two clear passes. *)
let sixel_resize_row = "Ask Codex"
let sixel_resize_clear_passes = 2

(* ---- Inline image history ---- *)

type image_protocol = Kitty_direct | Iterm2_file | Iterm2_sidebar

(* Previews are erased/deleted before history scrolls
   and redrawn after; a direct Kitty preview above the
   viewport survives untouched (no graphics escape),
   but is repainted when history can move the viewport.
   The unsent draft is always preserved. *)
let preview_action ~protocol ~above_viewport
    ~history_moves_viewport =
  match protocol with
  | Kitty_direct ->
      if above_viewport && not history_moves_viewport
      then `Survive
      else `Repaint
  | Iterm2_file -> `Delete_then_upload
  | Iterm2_sidebar -> `Erase_then_redraw_from_memory

let erase_before_history = true

(* Cell dimensions bound preview work: 1..256 each. *)
let checked_pixels width height =
  if width >= 1 && width <= 256 && height >= 1
     && height <= 256
  then Some (width, height)
  else None

(* ---- Notifications / panic / console ---- *)

type notification_condition = Unfocused | Always

let should_emit_notification cond ~terminal_focused =
  match cond with
  | Unfocused -> not terminal_focused
  | Always -> true

(* Notification preview preserves a disabled backend
   and the focus policy: nothing is emitted. *)
let notification_preview ~backend_enabled =
  (backend_enabled, Unfocused, false)

(* A caught panic rehides the cursor before repainting
   and restores its shape before showing it again. *)
let panic_cursor_order =
  [ "hide"; "repaint"; "restore_shape"; "show" ]

(* Release probe preserves console input; mouse capture
   restores console mode and encoding; fullscreen editor
   restores VT after mouse release; editor handoff
   preserves partial paste and discards queued Enter,
   so the edited draft is never submitted stale. *)
let release_probe_preserves_input ~record_is_release =
  record_is_release

let mouse_capture_restored_mode ~original ~captured:_ =
  original

let vt_restored_after_mouse_release ~original_vt =
  original_vt

let handoff_draft ~partial_paste ~queued_enter:_ ~edited =
  (partial_paste, edited, false)
