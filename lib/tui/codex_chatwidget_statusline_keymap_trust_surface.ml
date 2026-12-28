(* Chatwidget statusline, keymap and directory trust.
   Upstream: chatwidget/quick_dials.rs,
   chatwidget/rate_limits.rs, chatwidget/recap.rs,
   chatwidget/rendering.rs, chatwidget/replay.rs,
   chatwidget/reset_credits.rs, chatwidget/review.rs,
   chatwidget/session_header.rs,
   chatwidget/settings_popups.rs,
   chatwidget/statusline_state/{account,usage}.rs,
   chatwidget/thread_usage.rs, chatwidget/tui_mode_picker.rs,
   chatwidget/user_messages.rs,
   app_backtrack/prompt_navigation.rs,
   clipboard_copy/wsl.rs, clipboard_paste/{image_job,macos,
   text}.rs, config_panel/{mod,render,toggle}.rs,
   keymap/{navigation,vim_search}.rs,
   keymap_setup/capture.rs, onboarding/directory_trust.rs
   non-test bodies at 52baeae.  Host effects are explicit
   plans; wording follows upstream.  ococ overlap:
   tui_dialog/tui_input shapes registered only. *)

(* Upstream declarations transcribed:
   QuickDialConfirmationHeader, RATE_LIMIT_WARNING_THRESHOLDS,
   show_recap_loading, clear_recap_loading, NewBackendControl,
   FragmentNeighbors, ResetCreditOption, reset_credit_options,
   ReviewState, SessionHeader, open_theme_picker,
   open_experimental_popup, RateLimit, Cost,
   THREAD_USAGE_SETTLEMENT_DELAYS, THREAD_USAGE_RETRY_DELAYS,
   show_tui_mode_picker, DispatchReceipt,
   prompt_navigation_footer, write_writer, TIMEOUT,
   clipboard_image, decode_representation,
   start_windows_reader, RIGHT_CLICK_PASTE_DESCRIPTION,
   ConfigPanelHeader, ConfigToggle, with_vim_navigation,
   VimSearchKeymap, configure_transcript_and_vim_defaults,
   KeymapCaptureView, accepts_input_when_disconnected,
   DirectoryTrustOptions, check_directory_trust *)

(* ---- chatwidget/quick_dials.rs ---- *)

type quick_dial_confirmation_header =
  Quick_dial_confirmation_header of string list

(* ---- chatwidget/rate_limits.rs ---- *)

let rate_limit_warning_thresholds = [ 50.0; 75.0; 90.0; 95.0 ]

(* ---- chatwidget/recap.rs ---- *)

(* Flush the answer stream (with separator) and active cell,
   install the recap loading cell (animated only with
   animations and progress effects), bump revision, redraw.
   Clearing only removes a loading cell. *)
let show_recap_loading_plan ~animations ~progress_effects =
  (animations && progress_effects,
   `Flush_stream_flush_cell_install_bump_redraw)

let clear_recap_loading_plan ~has_active ~is_loading_cell =
  if has_active && is_loading_cell then
    `Clear_bump_redraw
  else `Return

(* ---- chatwidget/rendering.rs ---- *)

type new_backend_control = {
  nbc_line : string;
  nbc_marker : (int * string) option;
}

(* ---- chatwidget/replay.rs ---- *)

(* Local item ID to the last observed ordering of items in
   its turn. *)
type fragment_neighbors = (string * (string * int) list) list

(* ---- chatwidget/reset_credits.rs ---- *)

type reset_credit_option = {
  rco_credit_id : string option;
  rco_name : string;
  rco_detail : string option;
  rco_description : string;
}

(* Available credits sorted by expiry (none last), capped
   at the non-negative available count.  Expiration is
   "Expires {time} on {%-d %b %Y}" local, "Expiration
   unavailable" for a bad timestamp, "Does not expire"
   without one; title/description trim and fall back to
   "Full reset" / "Reset your current usage limits".  An
   empty result still offers one id-less full reset. *)
let reset_credit_options_plan ~available_count ~credits =
  let limit = max 0 available_count in
  let available =
    List.filter (fun (_, status, _) -> status = "Available")
      credits
    |> List.sort (fun (_, _, a) (_, _, b) ->
           compare
             (Option.value a ~default:max_int)
             (Option.value b ~default:max_int))
  in
  let rec take n = function
    | [] -> []
    | _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take limit available

let reset_credit_expiration = function
  | Some (time, date) ->
      Printf.sprintf "Expires %s on %s" time date
  | None -> "Does not expire"

let reset_credit_fallback =
  { rco_credit_id = None; rco_name = "Full reset";
    rco_detail = None;
    rco_description = "Reset your current usage limits" }

(* ---- chatwidget/review.rs ---- *)

type review_state = {
  rs_recent_auto_review_denials : string list;
  rs_is_review_mode : bool;
  (* Snapshot of token usage to restore after review. *)
  rs_pre_review_token_info : string option option;
}

(* ---- chatwidget/session_header.rs ---- *)

type session_header = { sh_model : string }

let session_header_set_model header model =
  if header.sh_model <> model then { sh_model = model }
  else header

(* ---- chatwidget/settings_popups.rs ---- *)

(* Theme picker params from the configured theme, the
   codex home (when found) and the last rendered width,
   shown as a selection view. *)
let open_theme_picker_plan =
  `Build_params_from_theme_home_width_show_selection

(* Without a thread the popup is unavailable until startup
   completes; otherwise fetch experimental features over a
   oneshot and show the empty view awaiting the response. *)
let open_experimental_popup_plan ~has_thread =
  if has_thread then `Fetch_and_show_empty_view
  else
    `Info
      "Experimental features are unavailable until startup \
       completes."

(* ---- chatwidget/statusline_state/{account,usage}.rs ---- *)

type statusline_rate_limit = {
  srl_limit_id : string;
  srl_limit_name : string option;
  srl_primary_limit : string option;
  srl_secondary_limit : string option;
}

(* Both cost fields skip serialization when absent. *)
type statusline_cost = {
  sc_total_cost_usd : float option;
  sc_total_credits : float option;
}

(* ---- chatwidget/thread_usage.rs ---- *)

let thread_usage_settlement_delays_secs = [ 15; 60; 120 ]

let thread_usage_retry_delays_secs = [ 5; 15; 60 ]

(* ---- chatwidget/tui_mode_picker.rs ---- *)

(* Scrollback (native copy/paste/scrollback) vs Fullscreen
   (scroll within Codex), current marked from settings,
   dismiss-on-select with explicit confirmation, titled
   "TUI mode for next launch" with the restart footer. *)
let tui_mode_picker_items =
  [ (false, "Scrollback",
     "Native terminal copy, paste and scrollback");
    (true, "Fullscreen",
     "Scroll within Codex's fullscreen view") ]

let tui_mode_picker_chrome =
  ("TUI mode for next launch",
   "Restart to apply. Launch overrides still apply.")

(* ---- chatwidget/user_messages.rs ---- *)

(* Shared with snapshots taken while the command is in the
   app mailbox; dispatch records the client ID for
   reconciliation, restoring the input first records None. *)
type dispatch_receipt = string option option ref

(* ---- app_backtrack/prompt_navigation.rs ---- *)

(* No footer without an active overlay preview, or (with no
   overlay) during transcript interaction or failed history.
   Hints degrade by width: full, then "Browsing", compact,
   then bare keys; details comes from the open_transcript
   primary hint when bound. *)
let prompt_navigation_footer_plan ~preview_active ~overlay
    ~interaction ~history_failed ~has_details =
  if
    (not preview_active)
    || ((not overlay) && (interaction || history_failed))
  then None
  else
    Some
      ([ "Browsing transcript"; "Browsing" ],
       [ ("↑↓/jk", "scroll"); ("←→/hl", "prompts") ]
       @ (if has_details then [ ("key", "details") ] else [])
       @ [ ("↵", "rewind"); ("esc", "back") ])

(* ---- clipboard_copy/wsl.rs ---- *)

(* Writer errors are "{name}: {error}"; a non-success exit
   is "{name} exited with status {status}". *)
let wsl_write_writer_plan ~name = function
  | `Error error -> Error (name ^ ": " ^ error)
  | `Status (true, _) -> Ok ()
  | `Status (false, status) ->
      Error (name ^ " exited with status " ^ status)

(* ---- clipboard_paste/image_job.rs ---- *)

let clipboard_image_job_timeout_secs = 5

(* ---- clipboard_paste/macos.rs ---- *)

(* Read the first pasteboard image directly instead of
   arboard's TIFF request, which makes owners such as
   Vicinae generate a large TIFF for an original PNG/JPEG.
   A representation decodes from its bytes in the given
   format with default limits and orientation applied. *)
let macos_clipboard_image_plan ~has_items =
  if has_items then `First_image_in_autorelease_pool
  else `None

let macos_decode_representation_plan ~has_data =
  if has_data then `Decode_oriented_default_limits else `None

(* ---- clipboard_paste/text.rs ---- *)

(* Length-framed UTF-8 preserves every newline and
   whitespace, including empty text; neither prompt nor
   clipboard contents are evaluated as PowerShell.  The
   reader is powershell.exe -NoProfile -NonInteractive
   with piped stdin/stdout, null stderr, kill on drop. *)
let start_windows_reader_plan ~has_powershell =
  if has_powershell then
    ( [ "-NoProfile"; "-NonInteractive"; "-Command" ],
      `Spawn_length_framed_reader )
  else
    ([], `Error "Windows clipboard reader is unavailable")

let windows_reader_spawn_error =
  "could not start Windows clipboard reader"

(* ---- config_panel/{mod,render,toggle}.rs ---- *)

let right_click_paste_description =
  "Paste when nothing is selected, with Auto following \
   platform defaults and On also enabling macOS"

type config_panel_header = Config_panel_header of string list

type config_toggle =
  | Animations
  | Automatic_recaps
  | Auto_close_command_center
  | Collapse_turn_details
  | Composer_stars
  | Copy_on_select_clear_selection
  | Notifications
  | Paste_detection
  | Start_in_vim_mode
  | Status_line_colors
  | Tips

(* ---- keymap/navigation.rs ---- *)

(* Only Right opens a task: vim move-right bindings are
   imported only when Right is MoveRight, never Left/Right
   themselves, never unmodified Tab/BackTab/?/Backspace,
   dispatch tokens, reserved keys or already-bound keys;
   Left is never imported as a no-op over a native
   shortcut. *)
let with_vim_navigation_plan ~right_is_move_right ~code
    ~ctrl_or_alt ~dispatch_token ~reserved ~already_bound =
  right_is_move_right
  && (not (List.mem code [ "Left"; "Right" ]))
  && not
       (List.mem code [ "Tab"; "BackTab"; "Char('?')"; "Backspace" ]
        && not ctrl_or_alt)
  && (not dispatch_token) && (not reserved)
  && not already_bound

(* ---- keymap/vim_search.rs ---- *)

type vim_search_keymap = {
  vsk_forward : string list;
  vsk_backward : string list;
  vsk_next : string list;
  vsk_previous : string list;
}

(* Defaults are configured for Global find_transcript and
   Pager find/mark_markdown only when unconfigured; a
   default is withheld when a conflicting configured
   binding exists (overlapping actions, transcript actions
   for mark_markdown, Approval actions against Global),
   counting chord prefixes as conflicts. *)
let configure_transcript_and_vim_defaults_plan ~configured
    ~conflicting_configured =
  if configured then `Skip_configured
  else if conflicting_configured then `Withhold_default
  else `Install_default

let vim_search_default_targets =
  [ ("Global", "find_transcript"); ("Pager", "find");
    ("Pager", "mark_markdown") ]

(* ---- keymap_setup/capture.rs ---- *)

(* Deliberately transient: renders instructions, captures
   the requested strokes and emits their canonical config
   representation; it does not mutate config itself, since
   mutation needs the latest runtime keymap for conflicts
   and stale selections.  It accepts input disconnected. *)
type keymap_capture_view = {
  kcv_context : string;
  kcv_action : string;
  kcv_intent : string;
  kcv_capture_mode : string;
  kcv_first_stroke : string option;
  kcv_label : string;
  kcv_current_binding : string;
  kcv_complete : bool;
  kcv_error_message : string option;
}

let keymap_capture_accepts_input_when_disconnected = true

(* ---- onboarding/directory_trust.rs ---- *)

type directory_trust_options = {
  dto_resumed_thread : string option;
  dto_cancel : string option;
  (* Stop at the first interactive check so the caller can
     retry this resume when idle. *)
  dto_defer_resume : string option;
}

(* Connected means a non-embedded target.  Another client
   can load the saved task while consent is pending, so
   both folders are checked: the cwd, then a resumed
   thread's differing cwd on a local daemon, deduplicated
   in order; the trust host is Local unless the target
   uses a remote workspace. *)
let check_directory_trust_plan ~embedded ~local_daemon
    ~saved_cwd_differs ~remote_workspace =
  ( not embedded,
    (if local_daemon && saved_cwd_differs then
       [ "cwd"; "saved_cwd" ]
     else [ "cwd" ]),
    if remote_workspace then "Remote" else "Local" )
