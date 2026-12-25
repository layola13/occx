(* Pets frames, status helpers, agents overview and dots.
   Upstream: pets/frames.rs, status/helpers.rs,
   statusline_provider/descriptor.rs, app/account_status.rs,
   app/agent_message_consolidation.rs,
   app/agents_overview_{archive,discovery,grouping,new,
   selection}.rs, app/backend_{banner_fallback,preferences}.rs,
   app/clipboard.rs, app/cloud_{environments,open}.rs,
   app/cloud_rows/selection.rs, app/config_toggles.rs,
   app/dots/{directory,panel,reply_history}.rs non-test
   bodies at 52baeae.  Host effects are explicit plans;
   guard order and wording follow upstream.
   ococ overlap: mini/tui_dialog shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed: prepare_png_frames,
   glob_frame_files, compose_model_display, StatuslineProvider,
   from_tool, AccountEmailRequestId, refresh_account_email,
   consolidate_agent_message, archive_agents_overview_thread,
   unarchive_agents_overview_thread, SearchStart,
   WorkspaceGroup, workspace_group,
   agents_overview_retained_worktree_error, DockedSelection,
   prepare_agents_overview_removal,
   update_luna_reserve_reasoning, BackendPreferenceContext,
   handle_widget_key_action, finish_clipboard,
   LOADING_VIEW_ID, Phase, cloud_reader, accept_cloud_row,
   PendingToggles, discover_dot_for_agents,
   install_dot_directory, paint_dot_replies,
   handle_dot_panel_pointer, restart_from_latest,
   request_older, take_next_read *)

(* ---- pets/frames.rs ---- *)

(* Create the frame dir, expect frame_{index:03}.png for
   0..frame_count; a complete set is reused as-is, otherwise
   stale frame_*.png files are removed and every row/column
   cell is cropped (checked index/x/y arithmetic) and saved
   as PNG. *)
let prepare_png_frames_plan ~frame_count ~complete =
  let expected =
    List.init frame_count (fun index ->
        Printf.sprintf "frame_%03d.png" index)
  in
  (expected,
   if complete then `Reuse_expected
   else `Remove_stale_then_crop_rows_columns_save_png)

let prepare_png_frames_errors =
  [ "pet frame index overflow";
    "pet frame index does not fit usize";
    "pet frame index exceeds expected frame count";
    "pet frame x offset overflow"; "pet frame y offset overflow" ]

(* Missing dir yields no files; only frame_*.png names are
   collected, in read_dir order. *)
let glob_frame_files_plan ~dir_exists ~names =
  if not dir_exists then []
  else
    List.filter
      (fun name ->
        String.length name >= 10
        && String.sub name 0 6 = "frame_"
        && String.sub name (String.length name - 4) 4 = ".png")
      names

(* ---- status/helpers.rs ---- *)

(* Reasoning effort (lowercased) then summaries: none/off
   (trimmed, case-insensitive) is "summaries off", other
   non-empty values are lowercased, empty is dropped. *)
let compose_model_display model_name entries =
  let find key = List.assoc_opt key entries in
  let details = ref [] in
  (match find "reasoning effort" with
   | Some effort ->
       details :=
         !details
         @ [ "reasoning " ^ String.lowercase_ascii effort ]
   | None -> ());
  (match find "reasoning summaries" with
   | Some summary ->
       (* Rust str::trim (Unicode White_Space), not
          OCaml String.trim (ASCII only), matching
          status/helpers.rs compose_model_display. *)
       let summary =
         Codex_markdown_table_render.trim_whitespace summary
       in
       let lowered = String.lowercase_ascii summary in
       if lowered = "none" || lowered = "off" then
         details := !details @ [ "summaries off" ]
       else if summary <> "" then
         details := !details @ [ "summaries " ^ lowered ]
   | None -> ());
  (model_name, !details)

(* ---- statusline_provider/descriptor.rs ---- *)

type statusline_provider = {
  sp_id : string * string; (* server, tool *)
  sp_title : string;
  sp_plugin_label : string option;
  sp_uri : string;
  sp_plugin_id : string option;
}

(* From tool meta openai/ui entrypoints: exactly one valid
   statusline resourceUri (ui://, URL parses, no syntax
   violation other than embedded credentials) or None;
   multiple valid entrypoints warn and are ignored.  Title
   falls back to the tool name. *)
let statusline_provider_from_tool_plan ~server ~tool_name
    ~title ~plugin_id ~valid_uris =
  match valid_uris with
  | [ uri ] ->
      Some
        { sp_id = (server, tool_name);
          sp_title = Option.value title ~default:tool_name;
          sp_plugin_label = plugin_id;
          sp_uri = uri;
          sp_plugin_id = plugin_id }
  | [] -> None
  | _ -> None (* warn: multiple valid statusline entrypoints *)

let statusline_provider_multiple_warning =
  "ignoring MCP tool with multiple valid statusline entrypoints"

(* ---- app/account_status.rs ---- *)

type account_email_request_id = {
  aer_id : string;
  aer_backend_id : string;
  aer_provider_id : string;
  aer_provider : string option;
  aer_uses_openai_auth : bool;
}

(* Stamp a fresh request id (backend, quota provider,
   cloned provider, OpenAI-auth only when both the widget
   and the provider require it), then spawn a 30s-timeout
   read_account as "account-status-{id}"; only a Chatgpt
   account sends AccountEmailLoaded with identity, email,
   plan and workspace display. *)
let refresh_account_email_plan ~requires_openai_auth
    ~provider_requires_openai_auth ~provider_present =
  (30, "account-status-{request_id}",
   requires_openai_auth && provider_present
   && provider_requires_openai_auth,
   `Spawn_timeout_read_then_send_only_chatgpt_account)

(* ---- app/agent_message_consolidation.rs ---- *)

(* A deferred cell first enters the transcript overlay and
   native history (insert-and-append-table only under
   VerifyTableRows with no overlay, no replay buffer and
   no pending reflow, else defer), then stream fragments
   are grouped; the final suffix is appended only when
   append_table, a native width, fragments = emitted =
   range length, a non-empty range and (one fragment or a
   printed width) all hold. *)
let consolidate_agent_message_plan ~deferred ~verify_table_rows
    ~overlay ~replay_buffer ~pending_reflow ~native_width
    ~fragments ~emitted ~range_len ~printed_width =
  let append_table =
    deferred && verify_table_rows && not overlay
    && not replay_buffer && not pending_reflow && native_width
  in
  (append_table,
   append_table && native_width && fragments = emitted
   && range_len = fragments && range_len > 0
   && (fragments = 1 || printed_width))

(* ---- app/agents_overview_archive.rs ---- *)

(* Pending archives forget the id from restored first; an
   already-removed thread returns without moving selection
   again.  Otherwise a saved copy is kept only for an
   active, same-backend, non-cloud search whose root thread
   still matches the lowercased query; the thread is
   removed, marked archived and the search records the
   archive change. *)
let archive_agents_overview_thread_plan ~already_removed
    ~active_search ~same_backend ~cloud_handle ~is_root
    ~matches_query =
  if already_removed then `Clear_restored_then_return
  else
    `Remove_and_mark_archived
      (active_search && same_backend && not cloud_handle
       && is_root && matches_query)

(* A restored runtime cannot own a pre-archive request:
   dynamic-tool tasks for the thread are dropped unless
   deferred work is protected by another backend's archive
   block; pending archives of the owner (or protecting the
   id) record it restored, removed/archived marks clear, a
   search match returns to the thread table, archived pins
   drop it, pin refresh is requested and the id joins the
   refresh set and search archive changes. *)
let unarchive_agents_overview_thread_plan ~owner_matches
    ~protects =
  (owner_matches || protects,
   `Clear_marks_restore_search_match_drop_pin_request_refresh)

(* ---- app/agents_overview_discovery.rs / grouping.rs ---- *)

(* SearchStart = (Vec<(Thread, bool)>, bool, HistoryCursor);
   WorkspaceGroup = (AgentsOverviewProjectGroup, PathBuf). *)
type search_start = (string * bool) list * bool * string

type workspace_group = string * string

let workspace_group_plan ~group ~directory_key =
  (group, directory_key)

(* ---- app/agents_overview_new.rs ---- *)

let agents_overview_retained_worktree_error ~reason ~root =
  Printf.sprintf
    "%s A checkout was retained at %s; remove it with \
     `git worktree remove <checkout-path>` from the source \
     repository if it is no longer needed."
    reason root

(* ---- app/agents_overview_selection.rs ---- *)

type docked_selection = {
  ds_thread_id : string;
  ds_close_dock_id : string option;
}

(* Selection after removal falls back to the current
   selection; nothing happens unless that thread is in the
   removed set, else the overview view recomputes it. *)
let prepare_agents_overview_removal_plan ~selected ~removed =
  match selected with
  | Some id when List.mem id removed -> `Recompute_from_view
  | _ -> `Return

(* ---- app/backend_banner_fallback.rs ---- *)

(* A picker left open during recovery or a task switch must
   not affect the new model: active thread, widget thread
   and the Luna reserve model must all still match.  Then
   follow the transcript, send effort + collaboration mode,
   and only on success set the widget (and plan-mode)
   reasoning effort. *)
let update_luna_reserve_reasoning_plan ~active_matches
    ~widget_matches ~is_luna_reserve_model ~sent ~plan_mode =
  if not (active_matches && widget_matches && is_luna_reserve_model)
  then `Return
  else if not sent then `Follow_and_send_only
  else if plan_mode then `Set_widget_and_plan_effort
  else `Set_widget_effort

(* ---- app/backend_preferences.rs ---- *)

(* Host inputs for the new-thread preference; a cloud
   thread's cwd/credentials never decide where it is saved.
   test_cloud_environments is cfg(test) only upstream. *)
type backend_preference_context = {
  bpc_local_cwd : string option;
  bpc_cli_cloud_environment : string option;
  bpc_auth : string;
  bpc_project_root_markers : string list;
}

(* ---- app/clipboard.rs ---- *)

(* None is a no-op; DotSubmitted closes the dot exchange
   and jumps to latest only when the dot composer is
   focused; CopyLastResponse copies Markdown and shows the
   "last message" result.  Implicit (empty-paste) image
   paste requires composer context, online, no overlay,
   terminal focus and a direct clipboard session; a text
   fallback with no right-click target returns; a busy
   clipboard returns silently when implicit, else reports
   "Clipboard busy; try again". *)
let handle_widget_key_action_plan = function
  | "None" -> `Noop
  | "DotSubmitted" -> `Close_dot_exchange_jump_latest_if_focused
  | "CopyLastResponse" -> `Copy_markdown_show_last_message_result
  | "PasteImage" -> `Guarded_image_paste
  | _ -> `Other

let clipboard_busy_message = "Clipboard busy; try again"

let paste_image_implicit_allowed ~composer_context ~offline
    ~overlay ~terminal_focused ~direct_session =
  composer_context && not offline && not overlay
  && terminal_focused && direct_session

(* Finish image paste with composer-open = no overlay;
   composer visibility is owned-screen-and-open or dot
   composer focused.  A clipboard completion is fanned out
   to every thread view (voice included): focused threads
   get copy feedback, rendered selection finishes, visible
   (focused or passive) transcripts finish copy, unfocused
   threads finish the pending select-exit key. *)
let finish_clipboard_plan ~overlay ~owned_screen ~dot_focused
    ~completion =
  let composer_open = not overlay in
  (composer_open,
   (owned_screen && composer_open) || dot_focused,
   if completion then `Fan_out_to_thread_views else `No_completion)

(* ---- app/cloud_environments.rs / cloud_open.rs ---- *)

let loading_view_id = "cloud_environment_loading"

type cloud_open_phase = Preparing | Committing | Canceled

(* Build the preview and an empty pager-keymap transcript
   reader, then a CloudOpen in Preparing (set_phase called
   even though the field already holds it). *)
let cloud_reader_plan =
  (Preparing, `Preview_empty_reader_default_chords_no_items)

(* ---- app/cloud_rows/selection.rs ---- *)

(* Accepting a cloud row clears its manual mark and retry
   time, then finishes the selected search for the thread. *)
let accept_cloud_row_plan =
  `Remove_manual_clear_retry_finish_selected_search

(* ---- app/config_toggles.rs ---- *)

(* PendingToggles = HashMap<(BackendId, Setting), Pending>. *)
type pending_toggles = ((string * string) * string) list

(* ---- app/dots/directory.rs ---- *)

(* Discovery requires the TuiDots feature, online, and an
   embedded or local-daemon target; it stamps Loading(id),
   repaints, and spawns connect+catalog: failure sends
   Discovered(id, None), success sends the client/catalog
   and then the primary personal room's latest-message
   time when present. *)
let discover_dot_for_agents_plan ~feature_enabled ~offline
    ~embedded_or_local_daemon =
  if feature_enabled && not offline && embedded_or_local_daemon
  then `Loading_spawn_connect_catalog
  else `Return

(* A stale id is ignored; no result is Failed + repaint.
   A queued-login check failure resets the directory,
   clears an opening dot's display name, and on
   LoginChanged forgets the stale login and rediscovers
   when the overview has a selection, else Failed. *)
let install_dot_directory_plan ~id_matches ~has_result
    ~login_check_ok ~login_changed ~overview_selected =
  if not id_matches then `Ignore_stale
  else if not has_result then `Failed_repaint
  else if login_check_ok then `Install_catalog
  else if login_changed && overview_selected then
    `Reset_forget_stale_rediscover
  else `Reset_failed_repaint

(* ---- app/dots/panel.rs ---- *)

(* Only a dot-exchange transcript overlay paints; editing
   reserves min(3, height/3) rows so a message and its
   navigation hint stay above a growing draft.  The bottom
   pane is unfocused when not editing, dot-reply panel,
   height-limited, with the command popup as overlay only
   while editing. *)
let paint_dot_replies_plan ~is_dot_exchange ~editing ~height =
  if not is_dot_exchange then None
  else
    let reserve = if editing then min 3 (height / 3) else 0 in
    Some (reserve, if editing then `Overlay else `Hidden)

(* The room dismisses replies; composer and reader share a
   draft and exchange focus.  Non-mouse events and a modal
   or non-dot overlay return false; a dismiss press eats
   drags and its own release, a new press clears it; an
   unmodified left press in the composer focuses it, and
   editing drags/releases route to composer mouse handling
   with copy-selection first. *)
let handle_dot_panel_pointer_plan ~is_mouse ~dismiss_press
    ~kind ~is_dot_exchange ~modal =
  if not is_mouse then `Return_false
  else if dismiss_press && kind = "DragLeft" then `Return_true
  else if dismiss_press && kind = "UpLeft" then
    `Take_dismiss_press
  else if (not is_dot_exchange) || modal then `Return_false
  else `Route_press_and_composer_mouse

(* ---- app/dots/reply_history.rs ---- *)

(* Restart from latest: through is the minimum created_at
   over replies and every drained refresh/requested read,
   targets are all reply keys plus drained targets, before
   clears and the merged read queues. *)
let restart_from_latest_plan ~reply_times ~old_throughs =
  let through =
    List.fold_left
      (fun acc t -> match acc with
         | None -> Some t
         | Some a -> Some (min a t))
      None (reply_times @ old_throughs)
  in
  (through, `Clear_before_queue_merged_read)

(* Requesting older clears the failure and queues a
   before-read only when nothing is requested or refreshing
   and a before cursor exists. *)
let request_older_plan ~requested ~refresh_empty ~has_before =
  if (not requested) && refresh_empty && has_before then
    `Clear_failure_queue_before
  else `Clear_failure_only

(* The next read is the front of the refresh queue, taken
   only with no failure and nothing already requested. *)
let take_next_read_plan ~failure ~requested ~refresh =
  if failure || requested then None
  else match refresh with [] -> None | head :: _ -> Some head
