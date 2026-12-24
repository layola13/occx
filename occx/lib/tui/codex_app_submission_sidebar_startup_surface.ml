(* App empty-state, experimental features, submission,
   sidebar and startup.  Upstream: app/empty_state_policy.rs,
   app/experimental_features.rs, app/feedback_upload.rs,
   app/footer_selection.rs, app/input/select_mode.rs,
   app/misalignment_policy.rs, app/provider/fields.rs,
   app/quick_dials.rs, app/thread_goal_actions.rs,
   app/thread_links.rs, app/user_turn_submission.rs,
   app/user_verification_errors.rs, app/realtime_delivery.rs,
   app/reconnect.rs, app/remote_control.rs,
   app/resize_reflow.rs, app/sidebar_close.rs,
   app/sidebar_document/{desktop_request,diff,footer}.rs,
   app/sidebar_model_documents.rs, app/sidebar_visibility.rs,
   app/startup_bootstrap.rs, app/status_line_settings.rs,
   app/task_agents.rs non-test bodies at 52baeae.  Host
   effects are explicit plans; guard order and wording
   follow upstream.  ococ overlap: mini/tui_input shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: first_screen_composer,
   ordinary_composer, fetch_experimental_features,
   save_experimental_features, FEEDBACK_DIR, upload_feedback,
   handle_rendered_selection_event,
   transcript_select_exit_key, select_mode_owns_chord,
   open_misalignment_review, provider_fields,
   restore_quick_dial_editor,
   EPHEMERAL_THREAD_GOAL_ERROR_MESSAGE, defer_parent_input,
   try_submit_user_turn, turn_start_settings,
   verification_failure, ReplayedVoiceTextCounts,
   with_network_policy, OPERATION_TIMEOUT,
   ADMIN_UPDATE_GUIDANCE, TerminalWidth, side_chat_parent,
   observe_side_chat_notification, DesktopRequest,
   DiffSource, DiffChunk, LINES_PER_CHUNK, PagerHints,
   start_queued_model_document, has_sidebar_link_history,
   return_from_sidebar_link, uses_server_owned_fresh_bootstrap,
   bootstrap_server_owned_start, save_status_line_provider,
   parked_trees, agents_mut *)

(* ---- app/empty_state_policy.rs ---- *)

(* Any non-startup transcript cell dismisses the empty-state
   animation; the composer is offered only when the ordinary
   composer exists and the animation is still eligible. *)
let first_screen_composer_plan ~all_startup_cells
    ~ordinary_composer ~eligible =
  (not all_startup_cells,
   if ordinary_composer && eligible then `Composer else `None)

(* Live content is evaluated even while another view owns
   the screen.  Raw mode never qualifies; rich mode needs
   no overlay, not detailed/search-editing/activity-focused,
   no selection range, and following or a pending latest
   selection (a refocus click without selected text stays
   an ordinary conversation). *)
let ordinary_composer_plan ~raw ~overlay ~detailed
    ~search_editing ~activity_focused ~selection_range
    ~following ~pending_latest =
  (not raw) && (not overlay) && (not detailed)
  && (not search_editing) && (not activity_focused)
  && (not selection_range) && (following || pending_latest)

(* ---- app/experimental_features.rs ---- *)

(* A reopened popup must discover values after the
   outstanding save: fetch waits on the feature-write lock,
   racing the response channel closing, under the
   "tui-experimental-features" request name. *)
let fetch_experimental_features_plan =
  ("tui-experimental-features",
   `Race_response_closed_vs_write_lock_then_fetch)

let experimental_feature_save_in_progress =
  "An experimental feature save is still in progress. Retry \
   after it finishes."

(* Save takes the write lock or warns and errors with the
   same message; the spawned write drops the guard before
   reporting, inserts a warning history cell for any
   warning/error even if the popup closed, then responds. *)
let save_experimental_features_plan ~lock_acquired ~warning =
  if not lock_acquired then `Warn_and_error_same_message
  else if warning then `Write_drop_guard_warning_cell_respond
  else `Write_drop_guard_respond

(* ---- app/feedback_upload.rs ---- *)

let feedback_dir = "feedback"

(* Typed FeedbackUpload request "feedback-upload-{uuid}"
   carrying feedback plus the optional model-request share;
   the response thread id is the result, failures wrap as
   "Failed to upload feedback". *)
let upload_feedback_plan =
  ("feedback-upload-{uuid}", "Failed to upload feedback")

(* ---- app/footer_selection.rs ---- *)

(* Selection is reset and unhandled unless the screen is
   owned, no overlay is up, and either warnings are active
   or no modal/popup/external-writer view is.  A mouse
   event needing refresh refreshes the owned transcript
   first; warning PageUp/PageDown clears and returns;
   copy-on-select settings and primary-selection
   availability are stamped before handling. *)
let handle_rendered_selection_event_plan ~owned_screen
    ~overlay ~warning_active ~no_modal_or_popup
    ~external_writer ~needs_refresh ~warning_page_key =
  if
    (not owned_screen) || overlay
    || ((not warning_active)
        && ((not no_modal_or_popup) || external_writer))
  then `Reset_selection_return_false
  else if warning_active && warning_page_key then
    `Refresh_if_needed_clear_return_false
  else
    `Stamp_copy_settings_handle
      (if needs_refresh then `Refresh_first else `Direct)

(* ---- app/input/select_mode.rs ---- *)

(* Only a Press with no modifiers on Esc, Enter or 'q'
   (after key normalization) is a select-mode exit key. *)
let transcript_select_exit_key_plan ~is_key ~press ~modifiers
    ~code =
  is_key && press && modifiers = "NONE"
  && List.mem code [ "Esc"; "Enter"; "Char('q')" ]

(* Select mode comes from the overlay transcript or, on the
   owned screen with no overlay, the focused document /
   transcript view.  Search editing owns Esc, unmodified
   Enter/PageUp/PageDown and Ctrl-C/N/P; otherwise
   non-release copy keys and the fixed select controls
   (Enter/Esc/q///o/y, Space with none-or-Ctrl, Ctrl
   v/n/g/$ and friends) are owned before chord contexts. *)
let select_mode_owns_chord_plan ~select_mode ~search_editing
    ~code ~modifiers ~release ~copy_key =
  if not select_mode then false
  else if search_editing then
    code = "Esc"
    || (modifiers = "NONE"
        && List.mem code [ "Enter"; "PageUp"; "PageDown" ])
    || (modifiers = "CONTROL"
        && List.mem code [ "Char('c')"; "Char('n')"; "Char('p')" ])
  else
    (not release)
    && (copy_key
        || (modifiers = "NONE"
            && List.mem code
                 [ "Enter"; "Esc"; "Char('q')"; "Char('/')"; "Char('o')";
                   "Char('y')"; "Char(' ')" ])
        || (modifiers = "CONTROL"
            && List.mem code
                 [ "Char(' ')"; "Char('v')"; "Char('n')"; "Char('g')";
                   "Char('$')" ]))

(* ---- app/misalignment_policy.rs ---- *)

(* Only the current review opens: show the confirmation,
   quote the continuation message first (bold heading,
   debug-quoted text, blank line) ahead of long findings
   without interpreting it, append the detailed explanation
   as Markdown, enter the alt screen and overlay it as
   "What we detected" with pager keys. *)
let open_misalignment_review_plan ~is_current
    ~has_continuation =
  if not is_current then `Return
  else
    `Open
      (has_continuation, "Continuation request (quoted)",
       "What we detected",
       `Confirm_quote_markdown_alt_screen_overlay_schedule)

(* ---- app/provider/fields.rs ---- *)

(* OpenAi has no fields.  A custom gateway returns early:
   name, endpoint (ManagedUrl only for external auth with
   no URL, else Url) and the auth field (Variable with the
   env key or None, ExternalAuth with its optional key).
   Bedrock: profile (blank filtered) and region.  GCP:
   project, location, credentials. *)
let provider_fields_plan = function
  | "OpenAi" -> []
  | "CustomGatewayNone" -> [ "Name"; "Url"; "Variable" ]
  | "CustomGatewayEnv" -> [ "Name"; "Url"; "Variable" ]
  | "CustomGatewayExternalNoUrl" ->
      [ "Name"; "ManagedUrl"; "ExternalAuth" ]
  | "CustomGatewayExternalUrl" ->
      [ "Name"; "Url"; "ExternalAuth" ]
  | "Bedrock" -> [ "Profile"; "Region" ]
  | "Gcp" -> [ "Project"; "Location"; "Credentials" ]
  | _ -> []

(* ---- app/quick_dials.rs ---- *)

(* Restoring a slot reopens its editor only when a dial
   exists for it. *)
let restore_quick_dial_editor_plan ~has_dial =
  if has_dial then `Open_editor_for_slot else `Noop

(* ---- app/thread_goal_actions.rs ---- *)

let ephemeral_thread_goal_error_message =
  "Goals need a saved session. This session is temporary.\n\
   Run `codex` to start a saved session, or `codex resume` \
   / `/resume` to reopen one."

(* ---- app/thread_links.rs ---- *)

(* Keep a parent's follow-ups queued while a link passes
   through it to a child: when the linked child is not the
   current view, pause the current widget's input and send
   the ResumeQueuedInput release. *)
let defer_parent_input_plan ~linked_child ~current_is_child =
  linked_child && not current_is_child

(* ---- app/user_turn_submission.rs ---- *)

(* Non-UserTurn commands return false.  A user prompt
   (trigger "user", StartOrSteer/StartIfIdle) on the root,
   active and widget thread records the first-prompt
   statusline metric.  A cloud QuestionAnswer intent
   becomes StartOrSteer during a turn, else StartIfIdle. *)
let try_submit_user_turn_plan ~is_user_turn ~trigger
    ~cloud_intent ~root_active_widget =
  if not is_user_turn then `Return_false
  else
    let is_user_prompt =
      trigger = "user"
      && List.mem cloud_intent [ "StartOrSteer"; "StartIfIdle" ]
    in
    `Submit
      ( is_user_prompt && root_active_widget,
        match cloud_intent with
     | "QuestionAnswerDuring" -> "StartOrSteer"
     | "QuestionAnswerIdle" -> "StartIfIdle"
        | other -> other )

(* Turn/start requires a user turn (unreachable otherwise).
   A selected server profile (pending first, then overview
   requested) supplies approval policy and reviewer;
   ordinary turns inherit the server reviewer rather than
   echoing its effective value.  Another thread's turn
   sends no policy; confirmed permissions are echoed to
   legacy servers without settings support. *)
let turn_start_settings_plan ~has_selected_profile
    ~widget_thread_matches ~has_confirmed ~settings_supported =
  if has_selected_profile then `Profile_policy_and_reviewer
  else if not widget_thread_matches then
    `No_policy_reviewer_only
  else if has_confirmed && not settings_supported then
    `Confirmed_policy_for_legacy_server
  else `Inherit_server_reviewer

(* ---- app/user_verification_errors.rs ---- *)

(* Non-server errors and undecodable details fall back to
   the local-binary service error; typed details map to
   verbatim messages per reason. *)
let verification_failure_message = function
  | "InvalidParams" ->
      "The local Codex binary could not verify this request."
  | "CredentialMissing" ->
      "No user-verification credential is available in the \
       local Codex binary."
  | "BiometricsUnavailable" ->
      "Biometric verification is currently unavailable on \
       this device."
  | "ProviderUnavailable" ->
      "User verification is unavailable for this request."
  | "UserCancelled" -> "User verification was cancelled."
  | "Interrupted" -> "User verification was interrupted."
  | "AuthenticationFailed" ->
      "Biometric verification did not succeed. The request \
       was cancelled."
  | "Timeout" ->
      "User verification timed out. The request was cancelled."
  | _ ->
      "Could not complete user verification with the local \
       Codex binary."

(* ---- app/realtime_delivery.rs ---- *)

(* ReplayedVoiceTextCounts = HashMap<(String, String), usize>. *)
type replayed_voice_text_counts = ((string * string) * int) list

(* ---- app/reconnect.rs ---- *)

(* A failed request can start recovery before the disconnect
   event: invalidate the network policy before the attempt,
   then finish the policy refresh on the reconnected session
   before restoring views that issue HTTP requests. *)
let with_network_policy_plan ~has_policy =
  if has_policy then
    `Invalidate_attempt_refresh_policy_then_ok
  else `Attempt_only

(* ---- app/remote_control.rs ---- *)

let remote_control_operation_timeout_secs = 30

let admin_update_guidance =
  "Contact your administrator to update the background \
   server for persistent remote control."

(* ---- app/resize_reflow.rs ---- *)

(* Full terminal width before transcript-specific layout
   reservations; built From a ratatui Size. *)
type terminal_width = Terminal_width of int

let terminal_width_of_size width = Terminal_width width

(* ---- app/sidebar_close.rs ---- *)

(* A side chat's parent is its side-thread record, else the
   sidebar pane whose chat tabs contain the target. *)
let side_chat_parent_plan ~side_record ~pane_contains =
  match side_record with
  | Some _ as parent -> parent
  | None -> pane_contains

(* Returns true when the backend removed a chat and its
   parked input can be retired.  Archived/deleted remove,
   unarchived does not; a name update cancels title
   generation for a displayed or owned side thread and
   returns false; other notifications return false.
   Discovery is invalidated, then removal needs a parent
   and an owner matching this backend (displayed when no
   owner is known) before SideChatArchived is sent. *)
let observe_side_chat_notification_plan ~notification
    ~displayed ~owner_matches ~has_parent =
  match notification with
  | "ThreadNameUpdated" -> `Maybe_cancel_title_return_false
  | "ThreadArchived" | "ThreadDeleted" ->
      if has_parent && (owner_matches || displayed) then
        `Invalidate_send_side_chat_archived_true
      else `Invalidate_return_false
  | "ThreadUnarchived" -> `Invalidate_return_false
  | _ -> `Return_false

(* ---- app/sidebar_document/{desktop_request,diff,footer}.rs ---- *)

type desktop_request =
  | Desktop_idle
  | Desktop_pending of { deadline : float; result : string }
  | Desktop_finished of { outcome : string; expires_at : float }

type diff_source = {
  ds_thread : string option;
  ds_pending : (string * string) option;
}

(* Keep the entire patch in order, but only decode ANSI and
   lay out nearby lines as the reader scrolls; continuations
   avoid blank rows between chunks. *)
type diff_chunk = Diff_chunk of string

let diff_lines_per_chunk = 128

(* Watch-only readers handle pager keys directly without
   dispatching pager chords. *)
type pager_hints = Single_keys | With_chords

(* ---- app/sidebar_model_documents.rs ---- *)

(* A queued model document starts only for the displayed
   widget thread, unzoomed, at least MIN_SPLIT_WIDTH, with
   document previews supported and available, no active
   view, divider drag, pane resize or sidebar focus, and no
   sidebar close/focus/link request pending.  The queued
   document pops from the backend queue, a frame is
   scheduled (another request may be ready), and the tab
   opens with Model origin. *)
let start_queued_model_document_plan ~source_matches ~zoomed
    ~wide_enough ~previews_supported ~preview_available
    ~active_view ~drag_or_resize ~sidebar_focus
    ~sidebar_pending =
  source_matches && (not zoomed) && wide_enough
  && previews_supported && preview_available
  && (not active_view) && (not drag_or_resize)
  && (not sidebar_focus) && not sidebar_pending

(* ---- app/sidebar_visibility.rs ---- *)

let has_sidebar_link_history_plan ~has_sidebar ~history_empty =
  has_sidebar && not history_empty

(* Pop link origins until one restores: an agent origin must
   still be a confirmed sidebar agent of the parent (else
   skip), restoring Subagents content; content the pane no
   longer has is dropped, a missing focus dismisses and
   unzooms returning true, missing content skips closed
   tabs, Sidebar focus becomes the closing focus, the
   snapshot refreshes and a Chooser refreshes sidebar
   files for the parent. *)
let return_from_sidebar_link_plan ~has_origin ~agent_confirmed
    ~has_focus ~has_content ~is_chooser =
  if not has_origin then `Return_false
  else if not agent_confirmed then `Skip_origin
  else if not has_focus then `Dismiss_unzoom_return_true
  else if not has_content then `Skip_closed_tab
  else if is_chooser then `Restore_refresh_files
  else `Restore_refresh_snapshot

(* ---- app/startup_bootstrap.rs ---- *)

(* Server-owned fresh bootstrap serves StartFresh/Exit only
   without a user-config-profile override. *)
let uses_server_owned_fresh_bootstrap ~selection
    ~has_profile_override =
  List.mem selection [ "StartFresh"; "Exit" ]
  && not has_profile_override

(* With no model and no effort choice the new-thread
   bootstrap runs, else the plain bootstrap; managed
   new-thread defaults then apply to config and launch
   choices. *)
let bootstrap_server_owned_start_plan ~has_model ~has_effort =
  if (not has_model) && not has_effort then
    `Bootstrap_for_new_thread_then_defaults
  else `Bootstrap_then_defaults

(* ---- app/status_line_settings.rs ---- *)

(* Default persists as "default", an MCP provider as an
   inline {server, tool} table at tui.status_line_provider;
   failure context is "Failed to save status line provider".
   The change metric is enabled_custom / returned_to_default
   / switched_custom, or none for same-kind reselection. *)
let save_status_line_provider_plan ~previous ~next =
  ( "tui.status_line_provider",
    "Failed to save status line provider",
    match (previous, next) with
    | "Builtin", "Mcp" -> Some "enabled_custom"
    | "Mcp", "Builtin" -> Some "returned_to_default"
    | "McpOld", "McpNew" -> Some "switched_custom"
    | _ -> None )

(* ---- app/task_agents.rs ---- *)

(* A child can be open as its own task and belong to a
   parked ancestor: parked trees are same-backend roots in
   the parked stores that are the key or contain it. *)
let parked_trees_plan ~same_backend ~parked ~is_key ~contains =
  same_backend && parked && (is_key || contains)

(* Mutable agents state is the task root's entry (created
   on demand) or the pending state without a root. *)
let agents_mut_plan ~has_task_root =
  if has_task_root then `Root_entry_or_default else `Pending
