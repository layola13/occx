(* Ambient pet handlers, Windows sandbox platform actions,
   right/middle-click paste policy and sidebar tab strip
   geometry surface.  Upstream: app/pets.rs (8 residual
   declarations), app/platform_actions.rs (8),
   app/right_click_paste.rs (8) and sidebar_tab_strip.rs
   (8) non-test bodies at 52baeae.  Host terminal/config
   effects are explicit plans; error taxonomy, guard order
   and geometry follow upstream.  ococ overlap: tui_dialog
   picker and mini footer shapes registered only; pet,
   sandbox, paste and tab policy are codex surface. *)

(* Upstream declarations transcribed: draw_pet_images, disable_ambient_pet_before_shutdown,
   handle_ambient_pet_image_render_error,
   handle_pet_picker_preview_image_render_error, handle_pet_selected,
   handle_pet_preview_loaded, handle_pet_selection_loaded,
   handle_configured_pet_loaded, WindowsSandboxHost,
   WindowsSandboxState, windows_sandbox_ready,
   windows_sandbox_setup_is_local,
   windows_sandbox_blocks_thread_switch, begin_windows_sandbox_setup,
   finish_windows_sandbox_setup_start, side_return_shortcut_matches,
   PendingPaste, PasteEnvironment, right_click_paste_target,
   start_right_click_paste, start_clipboard_text_paste,
   guard_pending_paste_submission, invalidate_right_click_paste,
   finish_right_click_paste, TAB_GAP, MIN_TAB_WIDTH, MAX_TAB_WIDTH,
   TabState, TabStrip, TabTarget, paint_toggle, paint_control *)

(* ---- app/pets.rs ---- *)

type pet_image_render_error =
  | Pet_terminal_error of string
  | Pet_asset_error of string

(* draw_pet_images: ambient first, then picker preview;
   a stale preview is cleared with a None request. *)
let draw_pet_images_plan ~has_preview_request ~should_clear_preview =
  [ `Draw_ambient;
    (if has_preview_request then `Draw_preview
     else if should_clear_preview then `Clear_preview
     else `No_preview) ]

(* disable_ambient_pet_before_shutdown: terminal clear
   errors propagate, asset errors only warn. *)
let disable_ambient_pet_before_shutdown = function
  | None -> `Ok
  | Some (Pet_terminal_error err) -> `Propagate err
  | Some (Pet_asset_error _) ->
      `Warn "failed to clear ambient pet image before shutdown feedback"

(* handle_ambient_pet_image_render_error: asset failure
   disables the pet for the session and clears; terminal
   failure at either step propagates. *)
let handle_ambient_pet_image_render_error ~clear_error = function
  | Pet_terminal_error err -> `Propagate err
  | Pet_asset_error _ ->
      (match clear_error with
       | Some (Pet_terminal_error err) -> `Propagate err
       | _ ->
           `Disable_and_clear
             "failed to render ambient pet image; disabling pet for session")

(* handle_pet_picker_preview_image_render_error: asset
   failure fails the preview render with the message and
   clears; the ambient pet stays enabled. *)
let handle_pet_picker_preview_image_render_error ~clear_error =
  function
  | Pet_terminal_error err -> `Propagate err
  | Pet_asset_error message ->
      (match clear_error with
       | Some (Pet_terminal_error err) -> `Propagate err
       | _ -> `Fail_preview_and_clear message)

(* handle_pet_selected: disabled pets ignore selection;
   otherwise loading popup + frame, async asset load. *)
let handle_pet_selected_plan ~pets_enabled =
  if not pets_enabled then `Ignore
  else `Loading_popup_schedule_frame_spawn_load

let pet_disable_error err = "Failed to disable pets: " ^ err

(* handle_pet_preview_loaded always schedules a frame *)
let handle_pet_preview_loaded_plan =
  [ `Finish_preview_load; `Schedule_frame ]

(* handle_pet_selection_loaded: a stale request id is a
   no-op Continue; load success persists the config edit
   before installing, save/load failures are distinct. *)
let handle_pet_selection_loaded_plan ~request_current ~load_ok
    ~save_ok =
  if not request_current then `Continue_noop
  else if not load_ok then `Error_load
  else if not save_ok then `Error_save
  else `Persist_then_install

let pet_save_error err = "Failed to save pet selection: " ^ err
let pet_load_error err = "Failed to load pet: " ^ err

(* handle_configured_pet_loaded frames only on acceptance *)
let handle_configured_pet_loaded ~accepted = accepted

(* ---- app/platform_actions.rs ---- *)

type windows_sandbox_host = Host_local | Host_mixed | Host_remote
  | Host_unknown

type windows_sandbox_state = {
  wss_setup_started : bool;
  wss_prompt_after_trust : bool;
  wss_pending_setup : bool;
}

(* windows_sandbox_ready: 5s readiness probe, Ready only *)
let windows_sandbox_ready_timeout_secs = 5

let windows_sandbox_ready ~timed_out ~status =
  (not timed_out) && status = Some "Ready"

let windows_sandbox_host ~remote_workspace ~widget_host =
  if remote_workspace then Host_remote else widget_host

(* windows_sandbox_setup_is_local: a local app server owns
   setup for embedded and daemon connections alike. *)
let windows_sandbox_setup_is_local ~local_server ~host =
  local_server && host = Host_local

(* windows_sandbox_blocks_thread_switch (Windows/test;
   false elsewhere) *)
let windows_sandbox_blocks_thread_switch ~is_windows ~setup_is_local
    ~pending_setup ~setup_started ~has_initial_message
    ~requires_elevated ~elevated_complete =
  is_windows && setup_is_local
  && (pending_setup || setup_started
      || has_initial_message && requires_elevated
         && not elevated_complete)

let windows_sandbox_mixed_warning =
  "Windows sandbox setup is unavailable when local and remote executors are configured together."

let windows_sandbox_config_error =
  "Could not read Windows sandbox configuration and requirements from the app server."

(* begin_windows_sandbox_setup: Elevated/Legacy map to
   Elevated/Unelevated; a pending setup reports still
   running only when it never started; config refresh and
   requirements allowance precede pending state; the start
   request times out at 15s. *)
let begin_windows_sandbox_setup_plan ~pending_setup ~setup_started
    ~config_ok ~allowed =
  if pending_setup then
    if setup_started then `Return_quietly
    else
      `Info
        "Windows sandbox setup is still running. Restart Codex to retry."
  else if not config_ok then `Return_quietly
  else if not allowed then
    `Info "That Windows sandbox option is disallowed by requirements."
  else `Start_setup 15

let windows_sandbox_setup_mode = function
  | "Elevated" -> "Elevated"
  | _ -> "Unelevated"

(* finish_windows_sandbox_setup_start: started=true is
   silent; timeout and lost response keep waiting with
   pending state intact; other outcomes clear pending,
   status and start time, retaining input. *)
let finish_windows_sandbox_setup_start = function
  | `Started -> `Silent
  | `Timed_out ->
      `Error_keep_waiting
        "Windows sandbox setup request timed out. Waiting for completion; restart Codex if it does not finish."
  | `Transport_or_deserialize ->
      `Error_keep_waiting
        "Windows sandbox setup response was lost. Waiting for completion or reconnection."
  | `Server_code (-32601) ->
      `Error_clear
        "Update the local app server to set up the Windows sandbox."
  | `Server_code _ | `Other_error ->
      `Error_clear "Windows sandbox setup failed."
  | `Not_started ->
      `Error_clear "Windows sandbox setup did not start."

(* side_return_shortcut_matches: Ctrl+C / Ctrl+D press *)
let side_return_shortcut_matches ~code ~ctrl ~kind =
  kind = "Press" && ctrl
  && (code = 'c' || code = 'C' || code = 'd' || code = 'D')

(* ---- app/right_click_paste.rs ---- *)

type pending_paste = {
  pp_thread : string option;
  pp_target : string;
  pp_source : string;
  pp_shortcut : string option;
  pp_image_error : string option;
}

type paste_environment = {
  pe_platform_default : bool;
  pe_ssh : bool;
  pe_wsl : bool;
  pe_owner : [ `App | `Terminal of string | `Unknown ];
}

(* PasteEnvironment.status: Off is silently false; inline
   mode, SSH, a terminal-owned paste and unidentifiable
   WSL Auto each explain themselves; On is unavailable on
   Android; Auto follows the platform default
   (Windows/Linux). *)
let paste_environment_status env ~mode ~transcript_owned ~android =
  if mode = "Off" then Ok false
  else if not transcript_owned then
    Error
      "Unavailable in inline mode; use your terminal's paste command"
  else if env.pe_ssh then
    Error "Unavailable over SSH; use your terminal's paste command"
  else
    match env.pe_owner with
    | `Terminal reason -> Error reason
    | owner ->
        if mode = "Auto" && env.pe_wsl && owner = `Unknown then
          Error
            "Auto cannot identify this WSL terminal; use On or your terminal's paste command"
        else if mode = "On" && android then
          Error "Unavailable on Android"
        else if mode = "On" then Ok true
        else Ok env.pe_platform_default

let paste_environment_allows env ~mode ~transcript_owned ~android =
  match
    paste_environment_status env ~mode ~transcript_owned ~android
  with
  | Ok allowed -> allowed
  | Error _ -> false

(* right_click_paste_target: shortcuts bypass source
   policy; Clipboard needs no selection anywhere and an
   allowing environment; Primary needs PRIMARY support.
   Owned screen (mouse only), overlay input and search
   editing all veto. *)
let right_click_paste_target_gate ~has_shortcut ~source
    ~has_selection ~environment_allows ~primary_available
    ~owned_screen ~overlay_owns_input ~search_editing
    ~has_target =
  let allowed =
    has_shortcut
    || match source with
       | "Primary" -> primary_available
       | _ -> (not has_selection) && environment_allows
  in
  ((has_shortcut || owned_screen)
   && not overlay_owns_input && not search_editing && allowed
   && has_target)

(* start_right_click_paste: right=Clipboard, middle=
   Primary; modifiers or an existing pending paste veto;
   the draft handoff settles held typing first. *)
let start_right_click_paste_plan ~button ~modifiers_empty
    ~pending_exists ~draft_handoff ~target_ok ~prepare_ok =
  let source =
    match button with
    | "Right" -> Some "Clipboard"
    | "Middle" -> Some "Primary"
    | _ -> None
  in
  match source with
  | None -> `Ignore
  | Some source ->
      if not modifiers_empty || pending_exists then `Ignore
      else if draft_handoff && (not target_ok || not prepare_ok)
      then `Ignore
      else `Start source

(* start_clipboard_text_paste outcomes *)
let start_clipboard_text_paste_outcome ~target_ok ~read
    ~image_error =
  if not target_ok then `Ignore
  else
    match read with
    | `Request -> `Pending_and_schedule_frame
    | `No_request ->
        (match image_error with
         | Some error -> `Error error
         | None -> `Ignore)
    | `Read_error error ->
        `Error (Option.value image_error ~default:error)

(* guard_pending_paste_submission: submit/queue keys wait
   for a fresh press after a pending draft paste; the
   pending notice shows on Press only. *)
let guard_pending_paste_submission ~has_pending ~is_key
    ~submit_or_queue ~target_is_draft ~target_still_matches
    ~kind =
  let guarded =
    has_pending && is_key && submit_or_queue && target_is_draft
    && target_still_matches
  in
  (guarded, guarded && kind = "Press")

(* invalidate_right_click_paste: real input invalidates
   before completion; Draw/Resize/FocusGained, mouse move,
   the initiating button's up/down, key release and the
   paste shortcut itself keep it. *)
let invalidate_right_click_paste_keep ~event ~source ~has_shortcut =
  match event with
  | `Draw | `Resize | `Focus_gained -> true
  | `Mouse_moved -> true
  | `Mouse_up button | `Mouse_down_no_modifiers button ->
      (not has_shortcut)
      && button
         = (if source = "Primary" then "Middle" else "Right")
  | `Key_release -> true
  | `Key_insert_shift | `Key_ctrl_v -> has_shortcut
  | `Paste | `Focus_lost | `Resume | `Other -> false

(* finish_right_click_paste: only a draw delivers; a moved
   target drops the pending paste; empty/failed reads
   surface the image error first. *)
let finish_right_click_paste_plan ~is_draw ~has_pending
    ~target_still_matches ~result =
  if not is_draw then `Pass_event
  else if not has_pending then `Drain_result_pass_event
  else if not target_still_matches then `Drop_pending_pass_event
  else
    match result with
    | `Not_ready -> `Pass_event
    | `Text text when text <> "" -> `Deliver_paste text
    | `Text _ -> `Error_or_pass
    | `Failed _ -> `Error_or_pass

(* ---- sidebar_tab_strip.rs ---- *)

let tab_gap = 1
let close_width = 3
let min_tab_width = 12
let max_tab_width = 22

type tab_state = Tab_absent | Tab_active | Tab_inactive

type tab_strip = {
  ts_ids : string list;
  ts_selected : string option;
}

type tab_target =
  | Target_tab of string
  | Target_close of string
  | Target_overflow of string * string
  | Target_add
  | Target_hide

(* strip_targets: one column is unusable, hide/add reserve
   up to 3 each at the right; preferred tab width is
   area/4 clamped 12..22; overflow gutters (2) appear only
   at width>=7; spare space widens tabs for close cells
   without reducing count; the window keeps the selected
   tab visible; gaps are noninteractive. *)
let strip_targets strip ~area_width =
  let width = max 0 (area_width - 1) in
  let hide = min width 3 in
  let plus = min (width - hide) 3 in
  let available = width - plus - hide in
  let targets = ref [] in
  let push target offset w =
    targets := !targets @ [ (target, offset, w) ]
  in
  if available > 0 && strip.ts_ids <> [] then begin
    let preferred =
      max min_tab_width (min max_tab_width (area_width / 4))
    in
    let stride = preferred + tab_gap in
    let capacity = max 1 ((available + tab_gap) / stride) in
    let overflow = List.length strip.ts_ids > capacity in
    let gutter = if overflow && available >= 7 then 2 else 0 in
    let space = available - 2 * gutter in
    let tab_width = min space preferred in
    let count =
      min
        ((space + tab_gap) / (tab_width + tab_gap))
        (List.length strip.ts_ids)
    in
    let room_per_tab = (space + tab_gap) / count - tab_gap in
    let tab_width = min (tab_width + close_width - 1) room_per_tab in
    let selected_index =
      let rec find i = function
        | [] -> None
        | id :: rest ->
            if Some id = strip.ts_selected then Some i
            else find (i + 1) rest
      in
      find 0 strip.ts_ids
    in
    let start =
      match selected_index with
      | None -> 0
      | Some index -> max 0 (index + 1 - count)
    in
    let visible =
      strip.ts_ids
      |> List.filteri (fun i _ -> i >= start && i < start + count)
    in
    if gutter > 0 && start > 0 then
      push
        (Target_overflow
           (List.nth strip.ts_ids (start - 1), "\xe2\x80\xb9"))
        0 1;
    let x = ref gutter in
    List.iter
      (fun id ->
        let close = if tab_width > close_width then close_width else 0 in
        let label = tab_width - close in
        push (Target_tab id) !x label;
        if close > 0 then push (Target_close id) (!x + label) close;
        x := !x + tab_width + tab_gap)
      visible;
    if gutter > 0 && start + count < List.length strip.ts_ids then
      push
        (Target_overflow
           (List.nth strip.ts_ids (start + count), "\xe2\x80\xba"))
        (available - 1) 1
  end;
  if plus > 0 then push Target_add available plus;
  if hide > 0 then push Target_hide (available + plus) hide;
  !targets

(* paint_control centers the glyph at width>=3 *)
let paint_control_text ~glyph ~width =
  if width >= 3 then " " ^ glyph ^ " " else glyph

(* paint_toggle shares the absent-tab style, hovered or
   not, in open and collapsed layouts. *)
let paint_toggle_plan ~glyph ~width ~hovered =
  (paint_control_text ~glyph ~width, hovered)
