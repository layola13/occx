(* App-event worktree/history/plugin shapes, Cloud file
   preview, realtime session requests, managed statusline
   policy, attachment files, backend banner actions,
   config-panel view stack and file-search popup.
   Upstream: app_event.rs (3 residual declarations),
   app_server_session/fs/cloud_preview.rs (3),
   app_server_session/realtime.rs (4),
   app_server_session/statusline.rs (4),
   attachment_files.rs (4), backend_banners/actions.rs
   (3), bottom_pane/config_panel.rs (4) and
   bottom_pane/file_search_popup.rs (4) non-test bodies at
   52baeae.  Host effects are explicit plans; wording and
   guard order follow upstream.  ococ overlap:
   tui_dialog/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed:
   ManagedWorktreeTransition, HistoryBatchEntryResponse,
   into_request_params, read_cloud_preview,
   resolve_document, resolve_cloud_path,
   thread_realtime_start, thread_realtime_stop,
   stop_realtime_on, thread_realtime_append_speech,
   PolicyConfig, check_managed_statusline,
   loaded_statusline_blocked, statusline_policy,
   ATTACHMENT_DIR, create_attachment_dir, write_attachment,
   write_approved_plan, USAGE_URL, WORKSPACE_USAGE_URL,
   BannerAction, update_config_panel, config_editor_opened,
   interrupt_config_editor_transition,
   observe_config_editor_transition_key_event,
   set_empty_prompt, set_matches, selected_match,
   calculate_required_height *)

(* ---- app_event.rs ---- *)

type managed_worktree_transition = {
  mwt_source_thread_id : string;
  mwt_source_cwd : string;
  mwt_manager : string;
  mwt_checkout : string;
  mwt_config : string;
  mwt_mode : string;
  mwt_name : string option;
}

type history_batch_entry_response = {
  hbe_offset : int;
  hbe_entry : string option;
}

let plugin_location_into_request_params = function
  | `Local marketplace_path -> (Some marketplace_path, None)
  | `Remote marketplace_name -> (None, Some marketplace_name)

(* ---- app_server_session/fs/cloud_preview.rs ---- *)

let max_snapshot_bytes = 8 * 1024 * 1024
let cloud_unavailable_message = "Cloud computer is no longer available."
let cloud_link_unidentified_message =
  "This link does not identify a Cloud computer."
let cloud_missing_cwd_message = "Missing Cloud working directory."
let cloud_outside_workspace_message =
  "File is outside this Cloud workspace."

let read_cloud_preview_plan ~is_cloud =
  if is_cloud then `Read_preview max_snapshot_bytes
  else `Error cloud_unavailable_message

(* Cloud links must identify their computer even when only
   one is current; local links resolve via the thread. *)
let resolve_document_plan ~is_cloud ~has_environment =
  if not is_cloud then `Resolve_thread_file
  else if has_environment then `Resolve_cloud_path
  else `Error cloud_link_unidentified_message

(* Base is cwd, else the single workspace root, else the
   path itself; the containing root is the longest root
   with a parent that strictly contains the path. *)
let resolve_cloud_path_plan ~cwd ~roots ~path =
  let base =
    match (cwd, roots) with
    | Some cwd, _ -> Some cwd
    | None, [ only ] -> Some only
    | None, _ -> Some path
  in
  match base with
  | None -> `Error cloud_missing_cwd_message
  | Some base -> `Resolve_against base

let cloud_containing_root roots path =
  let starts root =
    String.length path > String.length root
    && String.sub path 0 (String.length root) = root
  in
  List.fold_left
    (fun best root ->
      if starts root then
        match best with
        | Some b when String.length b >= String.length root ->
            best
        | _ -> Some root
      else best)
    None roots

(* ---- app_server_session/realtime.rs ---- *)

(* Client-managed handoffs, audio output, no startup
   context, existing-call transport, V3; live GA also
   flushes the transcript tail and uses the voice-backend
   observer. *)
let thread_realtime_start_plan ~thread_id ~call_id
    ~voice_session_id ~is_live_ga =
  ( "ThreadRealtimeStart", thread_id, Some true,
    (if is_live_ga then Some true else None), false, "Audio",
    Some false, Some call_id, Some voice_session_id,
    ("ExistingCall", call_id, is_live_ga), "V3",
    "thread/realtime/start failed in TUI" )

let thread_realtime_stop_plan thread_id =
  ("ThreadRealtimeStop", thread_id,
   "thread/realtime/stop failed in TUI")

let stop_realtime_on_plan = thread_realtime_stop_plan

let thread_realtime_append_speech_plan ~thread_id ~text =
  ("ThreadRealtimeAppendSpeech", thread_id, text,
   "thread/realtime/appendSpeech failed in TUI")

(* ---- app_server_session/statusline.rs ---- *)

type policy_config = {
  pc_config : string;
  pc_origins : (string * string) list;
}

(* The managed check runs once, only when enabled at
   startup and never for Cloud. *)
let check_managed_statusline_plan ~enabled_at_startup
    ~already_checked ~cloud =
  if (not enabled_at_startup) || already_checked || cloud
  then `Skip
  else `Read_policy_without_requirements

let loaded_statusline_blocked_plan ~enabled_at_startup ~cloud
    ~policy =
  enabled_at_startup && not cloud && policy = Some false

let statusline_policy_timeout_secs = 2

(* Requirements win when present; otherwise a legacy
   managed origin for features.<key> decides, and the
   policy is whether that feature is exactly true.  Any
   failure or the 2s timeout yields no policy. *)
let statusline_policy_plan ~read_requirements ~required
    ~managed_origin ~feature_value =
  if read_requirements && required <> None then required
  else if managed_origin then Some (feature_value = Some true)
  else None

(* ---- attachment_files.rs ---- *)

let attachment_dir = "attachments"

let attachment_home_missing_message =
  "App server did not report $CODEX_HOME; cannot create \
   attachment"

let create_attachment_dir_plan ~codex_home ~uuid =
  match codex_home with
  | None -> `Error attachment_home_missing_message
  | Some home ->
      `Create_all (home ^ "/" ^ attachment_dir ^ "/" ^ uuid)

let write_attachment_plan path = `Write_file path

let attachment_write_error_context path =
  "Could not write attachment " ^ path

let attachment_create_error_context path =
  "Could not create attachment directory " ^ path

(* A failed plan write removes the fresh directory. *)
let write_approved_plan_plan ~write_ok =
  if write_ok then `Ok "approved-plan.md"
  else `Remove_dir_and_error

(* ---- backend_banners/actions.rs ---- *)

let usage_url = "https://chatgpt.com/settings/usage"
let workspace_usage_url =
  "https://chatgpt.com/admin/usage-limits/workspace"

type banner_action =
  | Open_url of string
  | Notify_owner of string
  | Reset_usage

(* ---- bottom_pane/config_panel.rs ---- *)

(* Every view sees the update; redraw is always requested
   and the result is the OR over views. *)
let update_config_panel_plan results =
  (List.exists (fun x -> x) results, `Request_redraw)

let config_editor_opened_plan = `Notify_all_views
let interrupt_config_editor_transition_plan =
  `Clear_guard_and_notify_all_views

let observe_config_editor_transition_key_plan = function
  | "Press" | "Repeat" -> `Observe_while_covered
  | _ -> `Handle_key_release

(* ---- bottom_pane/file_search_popup.rs ---- *)

let max_popup_rows = 8

let set_empty_prompt_plan =
  `Clear_queries_waiting_matches_and_reset_state

(* Stale results for another query drop; matches cap at
   MAX_POPUP_ROWS and selection clamps into view. *)
let set_matches_plan ~query ~pending_query ~matches =
  if query <> pending_query then `Stale
  else
    `Apply
      ( query,
        List.filteri (fun i _ -> i < max_popup_rows) matches )

let selected_match matches = function
  | None -> None
  | Some index -> List.nth_opt matches index

(* One reserved row when empty, plus two border rows. *)
let calculate_required_height match_count =
  max 1 (min max_popup_rows match_count) + 2
