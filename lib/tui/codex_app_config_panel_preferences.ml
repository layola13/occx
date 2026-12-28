(* App config-panel preference persistence.
   Upstream (52baeae): app/config_panel.rs (314).
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer, tui_notty
   paint/notifications, tui_input editor, tui_dialog
   picker, permission.ml hybrid shape, tui_util width.
   ococ has no config-panel preference adoption, launch
   layer projection, or notification test generation;
   new-written codex surface.  0 lines moved.
   Approximations: config values as strings/tags, async
   config/fs/app-server calls as decision plans, Uuid
   strings, error formatting injected. *)

(* ---- load_local_config / load_local_settings ---- *)
(* Remote workspace/environment reloads TUI preferences
   from the launch directory; otherwise the active cwd.
   Bootstrap failure wording names the chosen cwd. *)
let local_settings_cwd ~remote_workspace ~launch_cwd ~active_cwd =
  if remote_workspace then launch_cwd else active_cwd

let rebuild_config_error cwd =
  "Failed to rebuild config for cwd " ^ cwd

(* Closing the picker neither restarts services nor
   applies pending feature changes: prefer_search_mcp
   is carried over from current settings, not reloaded. *)
let carry_over_prefer_search_mcp ~current ~reloaded:_ = current

(* show_raw_agent_reasoning: config value, else harness
   override, else false; and a different launch directory
   must not lift the active chat's opt-out (requires
   same cwd or already-enabled active config). *)
let show_raw_agent_reasoning ~config_value ~harness_override
    ~same_cwd ~active_enabled =
  let base =
    match config_value with
    | Some v -> v
    | None ->
        (match harness_override with Some v -> v | None -> false)
  in
  base && (same_cwd || active_enabled)

(* ---- update_reasoning_summary ---- *)
let reasoning_summary_timeout_secs = 5
let reasoning_summary_key = "model_reasoning_summary"
let reasoning_summary_offline_wording =
  "Reconnect to the app server to change reasoning summaries"
let reasoning_summary_unsupported_wording =
  "Update the connected app server to change reasoning summaries"
let reasoning_summary_timeout_wording = "server timed out"

(* Requested summary is batch-written (replace edit,
   no file path / expected version, no user reload)
   before the effective config is read back; a pure
   refresh (None) skips the write. *)
type reasoning_summary_step =
  | Bail_offline
  | Batch_write_then_read
  | Read_only

let reasoning_summary_step ~offline ~requested =
  if offline then Bail_offline
  else if requested then Batch_write_then_read
  else Read_only

(* Remote / local-daemon targets project the launch
   layers (launch value wins, else server summary) for
   both fallback (cached stack) and summary (fresh local
   load, falling back to the cached projection on error);
   other targets use the server summary for both. *)
let projected_summary ~launch_value ~server_summary =
  match launch_value with
  | Some v -> Some v
  | None -> server_summary

let reasoning_summary_pair ~remote_or_daemon ~server_summary
    ~cached_launch ~fresh_launch ~fresh_load_ok =
  if not remote_or_daemon then (server_summary, server_summary)
  else
    let fallback =
      projected_summary ~launch_value:cached_launch
        ~server_summary
    in
    let summary =
      if fresh_load_ok then
        projected_summary ~launch_value:fresh_launch ~server_summary
      else fallback
    in
    (summary, fallback)

(* Notice only when a change was requested: overridden
   beats cached-fallback beats plain saved. *)
let reasoning_summary_notice ~requested ~effective ~fallback =
  match requested with
  | None -> None
  | Some want ->
      Some
        (if effective <> Some want then
           "Saved · overridden by config or launch setting"
         else if effective <> fallback then
           "Saved · new chats may use cached settings if \
            reload fails"
         else "Saved · applies to new chats")

(* Error clears the cached panel summary; the error is
   shown as panel notice, and additionally as an error
   message only when requested and the panel did not
   refresh (panel closed). *)
let reasoning_summary_error_wording formatted =
  "Could not confirm reasoning summary setting: " ^ formatted

let reasoning_summary_error_plan ~requested ~panel_refreshed =
  ( None (* cached summary cleared *),
    requested,
    requested && not panel_refreshed )

(* ---- save_config_preference ---- *)
type config_preference =
  | Toggle_notifications of bool
  | Toggle_status_line_colors of bool
  | Toggle_start_in_vim_mode of bool
  | Toggle_other of string * bool
  | Copy_on_select of string
  | Mouse_scroll_speed of string
  | Notification_condition of string
  | Right_click_paste of string
  | Session_picker_layout of string
  | Resume_directory of string

(* Save order: apply edit to user config path; on error
   notice "Could not save: ..." and stop.  Reload local
   settings; on error notice "Saved, but could not
   reload: ..." and stop (edit already persisted). *)
type save_stage =
  | Apply_edit
  | Reload_settings
  | Adopt_and_apply

let save_failure_notice stage formatted =
  match stage with
  | Apply_edit -> Some ("Could not save: " ^ formatted)
  | Reload_settings ->
      Some ("Saved, but could not reload: " ^ formatted)
  | Adopt_and_apply -> None

(* Adoption side effects after reload, in order: adopt
   into local tui settings, apply live to chat widget,
   disabling notifications clears pending notification
   and pending test, custom filters copied to both
   settings copies, adopt into panel tui copy, status
   line colors refresh the status line, notification
   condition pushed to the terminal. *)
type adopt_effects = {
  clear_pending_notification : bool;
  refresh_status_line : bool;
  push_notification_condition : bool;
}

let adopt_effects preference ~notifications_enabled_after =
  { clear_pending_notification =
      (match preference with
       | Toggle_notifications _ -> not notifications_enabled_after
       | _ -> false);
    refresh_status_line =
      (match preference with
       | Toggle_status_line_colors _ -> true
       | _ -> false);
    push_notification_condition =
      (match preference with
       | Notification_condition _ -> true
       | _ -> false) }

(* Effective check per preference kind against reloaded
   settings; session-picker layout compares against the
   default when unset, mouse speed against Some(speed). *)
type resolved_values = {
  toggle_enabled : bool;
  copy_on_select : string;
  mouse_scroll_speed : string option;
  notification_condition : string;
  right_click_paste : string;
  session_picker_layout : string option;
  session_picker_default : string;
  resume_directory : string;
}

let preference_effective preference resolved =
  match preference with
  | Toggle_notifications want
  | Toggle_status_line_colors want
  | Toggle_start_in_vim_mode want ->
      resolved.toggle_enabled = want
  | Toggle_other (_, want) -> resolved.toggle_enabled = want
  | Copy_on_select mode -> resolved.copy_on_select = mode
  | Mouse_scroll_speed speed ->
      resolved.mouse_scroll_speed = Some speed
  | Notification_condition condition ->
      resolved.notification_condition = condition
  | Right_click_paste mode -> resolved.right_click_paste = mode
  | Session_picker_layout mode ->
      (match resolved.session_picker_layout with
       | Some v -> v
       | None -> resolved.session_picker_default)
      = mode
  | Resume_directory mode -> resolved.resume_directory = mode

(* Notice: not effective -> overridden wording; else
   start-in-vim -> new composers wording; else none.
   Effective saves refresh via the after-effective path
   (carrying the preference), others plain refresh; a
   frame is always scheduled at the end. *)
let save_notice preference ~effective =
  if not effective then
    Some "Saved · overridden by config or system setting"
  else
    match preference with
    | Toggle_start_in_vim_mode _ ->
        Some "Saved · applies to new composers"
    | _ -> None

let save_refresh_plan ~effective =
  if effective then `After_effective_save else `Plain_refresh

(* ---- notification test ---- *)
let notification_test_delay_secs = 5
let notification_test_title = "Codex notification test"
let notification_test_already_wording =
  "Test already scheduled · switch apps"
let notification_test_scheduled_wording =
  "Test scheduled in 5s · switch apps"
let notification_test_failed_wording =
  "Could not send test · check terminal connection"
let notification_test_sent_wording =
  "Test sent · check terminal/system settings"

(* Scheduling while one is pending only re-notices; the
   generation counter wraps (wrapping_add) so a stale
   timer from a cancelled/rescheduled test is rejected
   by generation mismatch at send time. *)
let schedule_notification_test ~pending ~generation =
  match pending with
  | Some _ -> (pending, generation, notification_test_already_wording)
  | None ->
      let generation = generation + 1 in
      ( Some generation, generation,
        notification_test_scheduled_wording )

(* Send: stale generation is a no-op; pending cleared
   before sending; notice is failure wording, else the
   focused-terminal capability notice when focused and
   present, else sent wording; panel notice falls back
   to an info message when the panel does not refresh. *)
let send_notification_test_plan ~pending ~generation ~sent
    ~terminal_focused ~focused_notice ~panel_refreshed =
  if pending <> Some generation then None
  else
    let notice =
      if not sent then notification_test_failed_wording
      else if terminal_focused then
        match focused_notice with
        | Some n -> n
        | None -> notification_test_sent_wording
      else notification_test_sent_wording
    in
    Some (notice, not panel_refreshed)

let app_config_panel_preferences_pins_hold =
  reasoning_summary_timeout_secs = 5
  && notification_test_delay_secs = 5
  && show_raw_agent_reasoning ~config_value:(Some true)
       ~harness_override:None ~same_cwd:false
       ~active_enabled:false = false
  && reasoning_summary_notice ~requested:(Some "auto")
       ~effective:(Some "auto") ~fallback:(Some "auto")
     = Some "Saved · applies to new chats"
  && save_notice (Toggle_start_in_vim_mode true) ~effective:true
     = Some "Saved · applies to new composers"
  && (let pending, generation, _ =
        schedule_notification_test ~pending:None ~generation:7
      in
      pending = Some 8 && generation = 8)
