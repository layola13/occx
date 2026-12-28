(* Live wiring for the keymap / terminal / theme /
   statusline decision surfaces (occx closing round,
   line F, 2026-12-28).  The support-round state modules
   pin the upstream decisions; this module is the adapter
   the live TUI loop actually calls, so a representative
   transition through the real entry points exercises the
   pinned decision instead of a duplicated hard-coded
   copy.  Fail-closed: an unmappable key is never
   captured, an unknown tmux key format suppresses
   REPORT_EVENT_TYPES, and the keyboard-enhancement
   disable env var wins over detection.  Registered
   unwired remainder: tmux modifyOtherKeys format probe
   (no live tmux query yet, unknown format treated
   conservatively), statusline MCP reader lifecycle
   (no live provider IO in the session loop), keymap
   chord/leader capture modes beyond single-key, and
   theme side-by-side wide preview geometry. *)

module State = Codex_keymap_terminal_theme_statusline_state
module Render_state = Codex_terminal_theme_statusline_render_state

(* ---------- keymap: event adapter ---------- *)

let state_event_of_key_event (ev : Codex_key.event) :
    State.event option =
  let mods : State.mods =
    { ctrl = ev.modifiers.ctrl;
      alt = ev.modifiers.alt;
      shift = ev.modifiers.shift;
      super_ = ev.modifiers.super_ }
  in
  let key =
    match ev.code with
    | Codex_key.Char c -> Some (State.Char (String.make 1 c))
    | Codex_key.Text t -> Some (State.Char t)
    | Codex_key.Enter -> Some State.Enter
    | Codex_key.Tab -> Some State.Tab
    | Codex_key.Back_tab -> Some State.BackTab
    | Codex_key.Esc -> Some State.Esc
    | Codex_key.Backspace -> Some State.Backspace
    | Codex_key.Delete -> Some State.Delete
    | Codex_key.Left -> Some State.Left
    | Codex_key.Right -> Some State.Right
    | Codex_key.Up -> Some State.Up
    | Codex_key.Down -> Some State.Down
    | Codex_key.Home -> Some State.Home
    | Codex_key.Page_up -> Some State.PageUp
    | Codex_key.Page_down -> Some State.PageDown
    | Codex_key.F n -> Some (State.F n)
    | Codex_key.End | Codex_key.Insert | Codex_key.Null
    | Codex_key.Modifier _ | Codex_key.Caps_lock
    | Codex_key.Menu | Codex_key.Print_screen
    | Codex_key.Scroll_lock | Codex_key.Pause ->
        None
  in
  Option.map (fun ekey -> State.ev ekey mods) key

(* ---------- keymap: leader chord dispatch ---------- *)

(* The one live leader chord: ctrl-x then p opens the
   presets panel (oracle leaderp frame).  Decision is
   the pinned chord_advance over chord_of_spec, not a
   hard-coded key comparison in the session loop. *)
let leader_chords =
  [ State.chord_of_spec "leader p" [ "chat" ] "presets" ]

type leader_decision =
  | Leader_pending (* prefix consumed, await completion *)
  | Leader_completed (* completion key matched *)
  | Leader_pass_through (* not part of the chord *)

let leader_decision ~pending (ev : Codex_key.event) =
  match state_event_of_key_event ev with
  | None -> Leader_pass_through
  | Some sev ->
      let pending_event =
        if pending then Some sev else None
      in
      (match
         State.chord_advance pending_event leader_chords
           [ "chat" ] sev
       with
       | _, State.Pending -> Leader_pending
       | _, State.Completed _ -> Leader_completed
       | _, State.PassThrough -> Leader_pass_through)

(* ---------- keymap: single-key capture gate ---------- *)

type capture_decision =
  | Capture_cancelled (* plain esc, nothing emitted *)
  | Capture_rejected of string (* stay open, show error *)
  | Capture_accepted (* caller persists its own spec *)

(* Gate for the live /keymap capture surface: pinned
   capture_handle in SingleKey mode decides; the caller
   keeps its existing spec spelling for persistence and
   conflict detection.  Formatting characters and
   unsupported F25+ keys are rejected instead of being
   silently bound (fail-closed). *)
let capture_decision ~context ~action ~label ~current
    (ev : Codex_key.event) =
  match state_event_of_key_event ev with
  | None ->
      Capture_rejected "Unsupported key. Choose another key."
  | Some sev ->
      let cap =
        { (State.new_capture ~mode:State.SingleKey ()) with
          context; action; label; current }
      in
      let cap = State.capture_handle cap sev in
      (match (cap.complete, cap.emitted, cap.error) with
       | true, Some _, _ -> Capture_accepted
       | true, None, _ -> Capture_cancelled
       | false, _, Some error -> Capture_rejected error
       | false, _, None ->
           Capture_rejected
             "Unsupported key. Choose another key.")

(* ---------- terminal: keyboard enhancement ---------- *)

(* Env snapshot the live enter path decides from; assoc
   list so checks drive the same code without mutating
   the process environment. *)
let terminal_env () =
  List.filter_map
    (fun name ->
      Option.map (fun value -> (name, value))
        (Sys.getenv_opt name))
    [ "TERM_PROGRAM"; "TERM"; "TMUX"; "TMUX_PANE";
      "GHOSTTY_RESOURCES_DIR";
      "CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT" ]

let terminal_name_of_env env =
  let get name = List.assoc_opt name env in
  match get "TERM_PROGRAM" with
  | Some "iTerm.app" -> State.Iterm2
  | Some "ghostty" -> State.Ghostty
  | _ ->
      if get "GHOSTTY_RESOURCES_DIR" <> None
         || get "TERM" = Some "xterm-ghostty"
      then State.Ghostty
      else if get "TERM" = Some "xterm-kitty" then State.Kitty
      else State.UnknownTerminal

(* Push sequence for terminal enter, or None when the
   disable env var turns enhancement off.  In tmux the
   modifyOtherKeys format is not probed live yet, so the
   unknown format suppresses REPORT_EVENT_TYPES (flags
   5) per the pinned decision; outside tmux/iTerm/Ghostty
   the historical flags 7 are preserved byte-for-byte. *)
let keyboard_enhancement_push env =
  let disabled =
    State.keyboard_enhancement_disabled_for
      (List.assoc_opt
         "CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT" env)
      false State.OtherDetection
  in
  if disabled then None
  else
    let in_tmux =
      State.tmux_session_detected
        (List.assoc_opt "TMUX" env)
        (List.assoc_opt "TMUX_PANE" env)
    in
    Some
      (State.keyboard_enhancement_ansi
         (terminal_name_of_env env) in_tmux None)

let keyboard_enhancement_reset =
  State.reset_keyboard_enhancement_ansi

(* ---------- theme: picker subtitle + preview ---------- *)

let theme_picker_subtitle ~home ~codex_home ~width =
  Render_state.theme_picker_subtitle ~home ~codex_home
    ~terminal_width:(Some width)

(* Narrow preview rows are the pinned render_state rows;
   the gutter format preserves the oracle-verified live
   bytes (context rows get two spaces, diff rows the
   marker directly against the code indent). *)
let theme_preview_lines () =
  List.map
    (fun (line_no, kind, code) ->
      let marker =
        match kind with
        | "added" -> "+"
        | "removed" -> "-"
        | _ -> " "
      in
      if marker = " " then
        Printf.sprintf "  %d  %s" line_no code
      else Printf.sprintf "  %d %s%s" line_no marker code)
    Render_state.narrow_preview_rows

(* ---------- statusline: default items ---------- *)

(* The live status line is the pinned default item set
   rendered by Codex_statusline; model_label already
   carries the reasoning suffix from the integrator, so
   reasoning_effort stays None and the bytes are
   unchanged. *)
let statusline_context ~model_label ~cwd_display ~thread_name
    : Codex_statusline.context =
  { Codex_statusline.empty_context with
    model =
      (if model_label = "" then None else Some model_label);
    current_dir =
      (if cwd_display = "" then None else Some cwd_display);
    thread_name }

let statusline_line ~model_label ~cwd_display ~thread_name =
  Codex_statusline.render
    (statusline_context ~model_label ~cwd_display
       ~thread_name)
    Codex_statusline.default_items

(* Per-item values in default order, for the styled twin;
   empty values are omitted exactly like the plain line. *)
let statusline_segments ~model_label ~cwd_display
    ~thread_name =
  let ctx =
    statusline_context ~model_label ~cwd_display ~thread_name
  in
  List.filter_map
    (fun id ->
      match Codex_statusline.render_item ctx id with
      | Some value when value <> "" -> Some (id, value)
      | _ -> None)
    Codex_statusline.default_items
