(* Bottom pane and chatwidget goal/permission surface.
   Upstream: bottom_pane/action_required_title.rs,
   bottom_pane/apply_patch_header.rs,
   bottom_pane/async_questions/render.rs,
   bottom_pane/feedback_note_view.rs,
   bottom_pane/hook_status.rs,
   bottom_pane/pending_input_preview.rs,
   bottom_pane/pending_thread_approvals.rs,
   bottom_pane/popup_consts.rs,
   bottom_pane/request_user_input/{mod,paging}.rs,
   bottom_pane/selection_picker_layout.rs,
   bottom_pane/unified_exec_footer.rs,
   bottom_pane/warnings_view.rs,
   bottom_pane/warnings_view_render.rs,
   chatwidget/completion.rs, chatwidget/connector_mentions.rs,
   chatwidget/copy_picker.rs,
   chatwidget/gateway_organization_notice.rs,
   chatwidget/goal_status.rs,
   chatwidget/luna_reserve_model.rs,
   chatwidget/notifications.rs,
   chatwidget/permission_shortcuts.rs,
   chatwidget/plugin_catalog.rs non-test bodies at 52baeae.
   Host effects are explicit plans; wording follows
   upstream.  ococ overlap: tui_dialog/permission shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed:
   ACTION_REQUIRED_PREVIEW_PREFIX,
   build_action_required_title_text, build_header,
   option_tip, FEEDBACK_POLICY_URL, HookStatus,
   PendingInputPreviewContent, PendingThreadApprovals,
   set_threads, accept_cancel_hint_line,
   try_consume_user_input_request, paging_keys,
   PickerLayoutSizes, picker_areas, UnifiedExecFooter,
   set_processes, set_keymap, scroll_mouse,
   WARNING_PANEL_CONTENT_ROWS, completion_cell,
   refresh_connector_mentions, on_connector_mentions_loaded,
   show_copy_picker, sync_gateway_organization_notice,
   GoalStatusState, goal_status_indicator_from_app_goal,
   open_luna_reserve_model_popup,
   AGENT_NOTIFICATION_PREVIEW_GRAPHEMES,
   handle_permission_shortcut, complete_permission_shortcut,
   REMOTE_MARKETPLACE_SECTIONS *)

(* ---- bottom_pane/action_required_title.rs ---- *)

let action_required_preview_prefix = "[ ! ] Action Required"

(* Prefix first, then each item's value in order, skipping
   the spinner and excluded items and missing values,
   joined with " | ". *)
let build_action_required_title_text prefix items =
  String.concat " | "
    (prefix
     :: List.filter_map
          (fun (item, excluded, value) ->
            if item = "Spinner" || excluded then None else value)
          items)

(* ---- bottom_pane/apply_patch_header.rs ---- *)

(* Optional bold "Thread: {label}" plus a blank line, then
   italic "Description: {reason or Apply proposed file
   edits}".  The chat directory (control chars replaced
   with U+FFFD) is shown separately from the destination
   only when an unqualified relative change path has no
   inferable absolute convention.  No changes is bold
   "Destination: unavailable"; each change adds its bold
   display label. *)
let build_apply_patch_header_plan ~thread_label ~reason ~cwd
    ~unqualified_relative ~change_labels =
  let description =
    match reason with
    | Some reason when reason <> "" -> reason
    | _ -> "Apply proposed file edits"
  in
  (thread_label, description,
   (match cwd with
    | Some _ when unqualified_relative -> cwd
    | _ -> None),
   if change_labels = [] then [ "unavailable" ]
   else change_labels)

(* ---- bottom_pane/async_questions/render.rs ---- *)

(* Dim "option {selected+1}/{len}", selected defaulting 0. *)
let async_question_option_tip ~selected ~len =
  Printf.sprintf "option %d/%d"
    (Option.value selected ~default:0 + 1)
    len

(* ---- bottom_pane/feedback_note_view.rs ---- *)

let feedback_policy_url =
  "https://help.openai.com/en/articles/5722486-how-your-data-is-used-to-improve-model-performance"

(* ---- bottom_pane/hook_status.rs ---- *)

type hook_status = {
  hs_message : string;
  hs_animations_enabled : bool;
}

(* ---- bottom_pane/pending_input_preview.rs ---- *)

(* Pending questions take over the shortcut for editing
   queued messages. *)
type pending_input_preview_content = Pending_input_preview_content of string

(* ---- bottom_pane/pending_thread_approvals.rs ---- *)

(* Widget listing inactive threads with outstanding
   approval requests; set_threads reports whether the list
   actually changed. *)
type pending_thread_approvals = { pta_threads : string list }

let pending_thread_approvals_set_threads current next =
  if current = next then (current, false) else (next, true)

(* ---- bottom_pane/popup_consts.rs ---- *)

(* Dim "Press {accept} {label}" and/or "{Press|or} {cancel}
   {label}", the second connector depending on whether the
   first span exists. *)
let accept_cancel_hint_line ~accept ~accept_label ~cancel
    ~cancel_label =
  let first =
    match accept with
    | Some hint -> [ "Press " ^ hint ^ " " ^ accept_label ]
    | None -> []
  in
  let second =
    match cancel with
    | Some hint ->
        [ (if first = [] then "Press " else "or ")
          ^ hint ^ " " ^ cancel_label ]
    | None -> []
  in
  String.concat "" (first @ second)

(* ---- bottom_pane/request_user_input/mod.rs ---- *)

(* The default consumer queues the request and consumes
   nothing back (None). *)
let try_consume_user_input_request_plan queue request =
  (queue @ [ request ], None)

(* ---- bottom_pane/request_user_input/paging.rs ---- *)

(* Use the same pair in the list and the editor so Tab
   never changes its meaning: candidate pairs in order are
   Alt/Ctrl PageUp-PageDown, Alt Home-End, Alt+Shift,
   Ctrl+Shift and Ctrl+Alt PageUp-PageDown; a key is free
   only when unbound (no binding or prefix) in both the
   Global+Chat+List and Global+Chat+Composer+Editor
   contexts.  The first complete pair wins; independent
   fallbacks are kept per side. *)
let paging_key_candidates =
  [ ("PageUp/PageDown", "ALT"); ("PageUp/PageDown", "CONTROL");
    ("Home/End", "ALT"); ("PageUp/PageDown", "ALT|SHIFT");
    ("PageUp/PageDown", "CONTROL|SHIFT");
    ("PageUp/PageDown", "CONTROL|ALT") ]

let paging_keys_plan pairs =
  let rec go fallback = function
    | [] -> fallback
    | (Some _ as up, (Some _ as down)) :: _ -> (up, down)
    | (up, down) :: rest ->
        let fallback =
          ( (match fst fallback with
             | Some _ as kept -> kept
             | None -> up),
            match snd fallback with
            | Some _ as kept -> kept
            | None -> down )
        in
        go fallback rest
  in
  go (None, None) pairs

(* ---- bottom_pane/selection_picker_layout.rs ---- *)

type picker_layout_sizes = {
  pls_header : int;
  pls_header_gap : int;
  pls_tabs : int;
  pls_search : int;
  pls_rows : int;
  pls_side : int;
}

(* Ten stacked areas [header; header_gap; tabs; tab_gap;
   search; indicators; rows; indicators; side_gap; side].
   Tabs clamp first, then search; minimum rows is 1 with
   tabs else 3; a one-row header (elision notice) is kept
   when it fits beside a result row; indicators take two
   rows when remaining >= minimum_rows + 2; gaps and the
   side panel yield to minimum rows. *)
let picker_areas_plan ~height sizes =
  let tabs = min sizes.pls_tabs height in
  let search = min sizes.pls_search (max 0 (height - tabs)) in
  let minimum_rows =
    min sizes.pls_rows (if tabs > 0 then 1 else 3)
  in
  let minimum_header =
    if sizes.pls_header > 0
       && height - tabs - search
          > (if sizes.pls_rows > 0 then 1 else 0)
    then 1
    else 0
  in
  let header =
    max minimum_header
      (min sizes.pls_header
         (max 0 (height - tabs - search - minimum_rows)))
  in
  let remaining = max 0 (height - header - tabs - search) in
  let indicators = if remaining >= minimum_rows + 2 then 1 else 0 in
  let remaining = remaining - (indicators * 2) in
  let minimum_rows = min (min sizes.pls_rows 3) remaining in
  let header_gap =
    if header > 0 then
      min sizes.pls_header_gap
        (max 0 (remaining - minimum_rows))
    else 0
  in
  let remaining = remaining - header_gap in
  let tab_gap =
    if tabs > 0 && search > 0 && remaining > minimum_rows
    then 1
    else 0
  in
  let remaining = remaining - tab_gap in
  let side =
    min sizes.pls_side (max 0 (remaining - minimum_rows - 1))
  in
  let side_gap = if side > 0 then 1 else 0 in
  let rows =
    min sizes.pls_rows (max 0 (remaining - side - side_gap))
  in
  [ header; header_gap; tabs; tab_gap; search; indicators;
    rows; indicators; side_gap; side ]

(* ---- bottom_pane/unified_exec_footer.rs ---- *)

(* Tracks active unified-exec processes, compact summary;
   set_processes reports actual change. *)
type unified_exec_footer = { uef_processes : string list }

let unified_exec_footer_set_processes current next =
  if current = next then (current, false) else (next, true)

(* ---- bottom_pane/warnings_view.rs ---- *)

(* set_keymap clones the runtime keymap in.  Wheel scroll
   needs rows inside the body area and a non-zero max
   offset; the offset saturates and clamps to the max. *)
let warnings_set_keymap_plan = `Clone_runtime_keymap

let warnings_scroll_mouse_plan ~wheel_rows ~offset ~max_offset =
  match wheel_rows with
  | None -> (offset, false)
  | Some _ when max_offset = 0 -> (offset, false)
  | Some rows ->
      (max 0 (min max_offset (offset + rows)), true)

(* ---- bottom_pane/warnings_view_render.rs ---- *)

let warning_panel_content_rows = 10

(* ---- chatwidget/completion.rs ---- *)

(* Live turns take the lifecycle elapsed-at-idle for this
   turn id, else the bottom-pane status elapsed, and stamp
   local now; replay takes neither.  The separator is
   produced once per rendered completion turn id. *)
let completion_cell_plan ~live ~lifecycle_elapsed
    ~status_elapsed =
  if not live then (None, false)
  else
    ( (match lifecycle_elapsed with
       | Some _ as elapsed -> elapsed
       | None -> status_elapsed),
      true )

(* ---- chatwidget/connector_mentions.rs ---- *)

(* Refresh thread-authorized installed apps, coalescing
   pending readiness retries: disabled connectors or no
   thread return; an in-flight refresh records pending as
   previous-or-force; otherwise local disables clear and
   FetchInstalledConnectorMentions is sent with the
   generation. *)
let refresh_connector_mentions_plan ~enabled ~has_thread
    ~in_flight ~pending ~force_refresh =
  if (not enabled) || not has_thread then `Return
  else if in_flight then
    `Coalesce_pending (Option.value pending ~default:false
                       || force_refresh)
  else `Clear_local_disabled_send_fetch force_refresh

(* Apply authorized installed apps preserving only newer
   local revocations: a stale generation returns; in-flight
   clears, notified ids reset; success keeps accessible ids
   and retains accessible+enabled+not-locally-disabled
   connectors into both snapshots, error only warns
   "failed to refresh installed app mentions: {err}"; a
   pending refresh then runs. *)
let on_connector_mentions_loaded_plan ~generation_matches
    ~ok ~pending =
  if not generation_matches then `Return_stale
  else if ok then
    `Apply_filtered_snapshot_then_pending pending
  else `Warn_then_pending pending

let connector_mentions_refresh_warning err =
  "failed to refresh installed app mentions: " ^ err

(* ---- chatwidget/copy_picker.rs ---- *)

(* Owned transcript mode delegates to SelectTranscriptCopy
   under a copy-input guard.  Otherwise choices start with
   the whole non-empty last response (Markdown), then copy
   targets from its source: code blocks as "{language} code"
   or "Code block" in plain text. *)
let show_copy_picker_plan ~owned_mode ~has_markdown =
  if owned_mode then `Select_transcript_copy_guarded
  else if has_markdown then
    `Whole_response_then_code_targets
  else `Code_targets_only

let copy_picker_code_label = function
  | Some language -> language ^ " code"
  | None -> "Code block"

(* ---- chatwidget/gateway_organization_notice.rs ---- *)

(* No notice clears an owned banner.  An owned, presented,
   undismissed notice whose banner lifecycle completed is
   dismissed, cleared and returns its dismiss params.  A
   dismissed notice, an applicable backend banner, or a
   presented security setup with an unfinished lifecycle
   suppresses it; an owned presented notice is left alone.
   Otherwise the security banner clears (preserving its
   dismissal) and an "Organization announcement" banner
   with a "Read full announcement" action takes the slot. *)
let sync_gateway_organization_notice_plan ~owns_banner
    ~has_notice ~presented ~dismissed ~lifecycle_done
    ~backend_banner ~security_presented =
  if not has_notice then
    if owns_banner then `Clear_banner_none else `None
  else if owns_banner && presented && (not dismissed)
          && lifecycle_done
  then `Dismiss_clear_return_params
  else if dismissed || backend_banner
          || (security_presented && not lifecycle_done)
  then `None
  else if owns_banner && presented then `None
  else `Clear_security_show_announcement

let gateway_organization_banner =
  ("Organization announcement", "Read full announcement")

(* ---- chatwidget/goal_status.rs ---- *)

type goal_status_state = {
  gss_goal : string;
  gss_observed_at : float;
}

(* Active and BudgetLimited carry usage, Complete carries
   Some completed usage, Paused/Blocked/UsageLimited are
   bare indicators. *)
let goal_status_indicator_from_app_goal = function
  | "Active" -> Some "Active{usage}"
  | "Paused" -> Some "Paused"
  | "Blocked" -> Some "Blocked"
  | "UsageLimited" -> Some "UsageLimited"
  | "BudgetLimited" -> Some "BudgetLimited{usage}"
  | "Complete" -> Some "Complete{usage}"
  | _ -> None

(* ---- chatwidget/luna_reserve_model.rs ---- *)

(* The preset is the normal model slug from the Luna
   reserve rate-limit snapshot, else the Luna model; none
   dismisses the view and reports unavailability.  Only the
   normal model's presentation/efforts are borrowed: the
   model becomes the Reserve model, keeping the authorized
   model and saved return target, under a "Select Model"
   header. *)
let open_luna_reserve_model_popup_plan ~has_preset =
  if has_preset then
    ( "Select Model",
      "Other models return when ordinary usage is available \
       again.",
      `Borrow_presentation_keep_reserve_model )
  else
    ( "Luna model settings are unavailable; please try \
       /model again in a moment.",
      "", `Dismiss_view_info_message )

(* ---- chatwidget/notifications.rs ---- *)

let agent_notification_preview_graphemes = 200

(* ---- chatwidget/permission_shortcuts.rs ---- *)

(* Next/previous permission-mode keys only; a modal or
   popup returns false, an already-pending shortcut and a
   missing thread consume the key, direct-input blocking
   reports the parent-owned message, and missing discovery
   requests permission profiles before cycling. *)
let handle_permission_shortcut_plan ~direction ~modal_or_popup
    ~pending ~blocks_direct_input ~has_thread ~has_discovery =
  match direction with
  | None -> `Return_false
  | Some _ when modal_or_popup -> `Return_false
  | Some _ when pending -> `Return_true
  | Some _ when blocks_direct_input ->
      `Parent_owned_error_return_true
  | Some _ when not has_thread -> `Return_true
  | Some _ when not has_discovery ->
      `Request_profiles_return_true
  | Some forward -> `Cycle_permission_mode forward

(* Completion clears pending only for the same thread. *)
let complete_permission_shortcut_plan ~current ~thread_id
    ~pending =
  if current = Some thread_id then false else pending

(* ---- chatwidget/plugin_catalog.rs ---- *)

type remote_marketplace_section = {
  rms_id : string;
  rms_label : string;
  rms_loading_tab_id : string;
  rms_loading_item_description : string;
  rms_marketplace_names : string list;
  rms_show_empty_tab : bool;
  rms_empty_item_name : string;
  rms_empty_item_description : string;
  rms_tab_order : string;
}

let remote_marketplace_sections =
  [ { rms_id = "workspace"; rms_label = "Workspace";
      rms_loading_tab_id = "workspace-loading";
      rms_loading_item_description =
        "This updates when workspace plugins finish loading";
      rms_marketplace_names =
        [ "REMOTE_WORKSPACE_MARKETPLACE_NAME" ];
      rms_show_empty_tab = true;
      rms_empty_item_name = "No workspace plugins available";
      rms_empty_item_description =
        "No workspace directory plugins are available";
      rms_tab_order = "WORKSPACE_SECTION_TAB_ORDER" };
    { rms_id = "shared-with-me"; rms_label = "Shared with me";
      rms_loading_tab_id = "shared-with-me-loading";
      rms_loading_item_description =
        "This updates when shared plugins finish loading";
      rms_marketplace_names =
        [ "REMOTE_WORKSPACE_SHARED_WITH_ME_MARKETPLACE_NAME";
          "REMOTE_WORKSPACE_SHARED_WITH_ME_PRIVATE_MARKETPLACE_NAME";
          "REMOTE_WORKSPACE_SHARED_WITH_ME_UNLISTED_MARKETPLACE_NAME" ];
      rms_show_empty_tab = false;
      rms_empty_item_name = "No shared plugins available";
      rms_empty_item_description =
        "No plugins have been shared with you";
      rms_tab_order = "SHARED_WITH_ME_SECTION_TAB_ORDER" } ]
