(* Session picker, sidebar openings, thread event buffer,
   thread-open restrictions, app-info conversion and
   session account reads.  Upstream: app/session_picker.rs
   (5 residual declarations), app/sidebar_loading.rs (5),
   app/thread_event_buffer.rs (5), app/thread_open.rs (5),
   app_info.rs (5) and app_server_session/account.rs (5)
   non-test bodies at 52baeae.  Host app/server effects
   are explicit plans; guard order and wording follow
   upstream.  ococ overlap: tui_dialog/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed:
   reconcile_saved_session_input, resume_picker_ready,
   open_resume_picker_for_backends,
   apply_resume_picker_selection, add_session_picker_error,
   Flight, Openings, can_cycle_scrollback_chats,
   scrollback_cycle_footer, finish_saved_release,
   MAX_COALESCED_AGENT_MESSAGE_DELTA_BYTES,
   MAX_BUFFERED_AGENT_MESSAGE_DELTA_BYTES,
   push_replay_notification, push_buffered_event,
   evict_overflowing_events, HistoryReadError, Restriction,
   from_error, read_history, prepare_widget,
   app_info_from_api, app_branding_from_api,
   app_review_from_api, app_screenshot_from_api,
   app_metadata_from_api, SessionAccount,
   read_thread_account, local_chatgpt_identity,
   read_auth_status_with_token, read_rate_limits *)

(* ---- app/session_picker.rs ---- *)

(* Reconcile a reopened queue against stored turns plus
   live buffered turns; confirmed ids are computed only
   when reconnect/steer/unconfirmed state needs them. *)
let reconcile_saved_session_input_plan ~has_channel
    ~reconnect_pending ~pending_steers ~unconfirmed =
  if not has_channel then []
  else
    [ "lock_store"; "reconcile_reopened_queue_turns_chain_live" ]
    @
    if reconnect_pending || pending_steers > 0 || unconfirmed
    then [ "confirmed_user_message_ids" ]
    else []

(* Local subtrees and the displayed attachment still need
   UI reconciliation: ready only when every pending
   archive belongs to another, cloud backend. *)
let resume_picker_ready ~selected_backend pending_archives =
  List.for_all
    (fun (backend_id, is_cloud) ->
      backend_id <> selected_backend && is_cloud)
    pending_archives

(* No picker backends: fixed error, then queued input may
   proceed, Continue.  A listening displayed backend owns
   the picker with root-or-displayed thread current. *)
let open_resume_picker_plan ~has_backends ~displayed_listening =
  if not has_backends then
    `Error_continue "No session backends are available."
  else if displayed_listening then `Displayed_owner
  else `First_backend_owner

(* Cross-backend resume during a finished archive waits
   for ArchiveFinished to clear the row: the selection is
   parked on the job and control continues. *)
let apply_resume_picker_selection_plan ~same_backend
    ~pending_archive_ok =
  if same_backend then `Resume_now
  else if pending_archive_ok then `Park_on_archive_job
  else `Resume_cross_backend

(* Picker errors show a dismiss-on-select return view
   only from the overview, and always add the error
   message to the chat. *)
let add_session_picker_error_plan ~overview_selected message =
  ( (if overview_selected then
       Some
         ( "Unable to resume session", message,
           "Return to command center", true )
     else None),
    message )

(* ---- app/sidebar_loading.rs ---- *)

type flight = {
  fl_request : string;
  fl_started_ms : int;
  fl_retired : bool;
  (* None while releasing an unclaimed subscription. *)
  fl_incoming : string option;
}

(* Background completions survive app event channel
   rotation on reconnect; the voice channel lets resume
   acknowledge a reset while normal completions pause. *)
type openings = {
  op_active : (string * flight) list;
  op_tx : string;
  op_completions : string;
  op_voice_tx : string;
  op_voice_rx : string;
}

let openings_default =
  { op_active = []; op_tx = "unbounded";
    op_completions = "unbounded"; op_voice_tx = "unbounded";
    op_voice_rx = "unbounded" }

let can_cycle_scrollback_chats ~enabled ~overlay_open
    ~completion_can_yield ~chooser_available =
  enabled && (not overlay_open) && completion_can_yield
  && chooser_available

(* Footer only while a cycle load/opening is pending:
   secondary "Switching chats..." plus Esc-to-cancel,
   inset width, at most 2 rows, keyboard focus, no
   cursor column. *)
let scrollback_cycle_footer ~pending ~esc_label =
  if not pending then None
  else
    Some
      ( "Switching chats\xe2\x80\xa6", esc_label, "to cancel", 2,
        "Keyboard", None )

(* Finishing a saved release removes only the matching
   request flight, then starts a queued saved chat when
   one waits. *)
let finish_saved_release_plan ~active_request ~request
    ~waiting_saved =
  if active_request <> Some request then []
  else
    [ "remove_active_flight" ]
    @ if waiting_saved then [ "StartQueuedSavedChat" ] else []

(* ---- app/thread_event_buffer.rs ---- *)

(* Keep merged text finite so continued streaming still
   reaches bounded replay eviction. *)
let max_coalesced_agent_message_delta_bytes = 4 * 1024
let max_buffered_agent_message_delta_bytes = 256 * 1024

(* A single oversized delta truncates the buffer and is
   dropped.  Otherwise a delta coalesces into the back
   notification when it is the same thread/turn/item,
   not at the attachment prefix boundary, and the merged
   length stays within the coalesced cap. *)
let push_replay_notification_plan ~delta_len ~at_prefix
    ~previous_matches ~previous_len =
  if delta_len > max_buffered_agent_message_delta_bytes then
    `Truncate_drop
  else if
    (not at_prefix) && previous_matches
    && previous_len + delta_len
       <= max_coalesced_agent_message_delta_bytes
  then `Coalesce
  else `Push

(* Buffered deltas add to the byte account (saturating);
   an Idle status reconciles a still-InProgress last
   turn that is the active turn, even for notifications
   buffered while resume fetched history. *)
let push_buffered_event_plan ~delta_len ~idle_status
    ~last_turn_in_progress ~last_is_active =
  ( delta_len,
    idle_status && last_turn_in_progress && last_is_active )

(* Evict from the front while over capacity or over the
   buffered-delta byte cap; each removal shrinks the
   attachment prefix (saturating) and notification
   removals mark truncation and refund delta bytes. *)
let evict_overflowing_events_plan ~len ~capacity ~delta_bytes
    removals =
  let rec loop len delta_bytes acc = function
    | [] -> List.rev acc
    | (is_notification, removed_delta) :: rest ->
        if
          len > capacity
          || delta_bytes
             > max_buffered_agent_message_delta_bytes
        then
          loop (len - 1)
            (max 0 (delta_bytes - removed_delta))
            ((is_notification, removed_delta) :: acc)
            rest
        else List.rev acc
  in
  loop len delta_bytes [] removals

(* ---- app/thread_open.rs ---- *)

let history_read_error report =
  "Failed to load chat history: " ^ report

type restriction =
  | Restrict_read_only of string
  | Restrict_provider of string

type thread_open_state = {
  tos_restriction : restriction option;
  tos_history_notice : string option;
}

(* Provider errors win over archived read-only reasons. *)
let thread_open_from_error ~provider_error ~read_only_reason =
  match provider_error with
  | Some error ->
      Some
        { tos_restriction = Some (Restrict_provider error);
          tos_history_notice = None }
  | None ->
      Option.map
        (fun reason ->
          { tos_restriction = Some (Restrict_read_only reason);
            tos_history_notice = None })
        read_only_reason

(* read_history maps failures through HistoryReadError
   and stores the notice beside the started thread. *)
let read_history_outcome = function
  | Ok (thread, notice) -> Ok (thread, notice)
  | Error report -> Error (history_read_error report)

(* Block startup input before the first history replay:
   provider errors show with no rejected message id,
   read-only threads show their reason. *)
let prepare_widget_plan = function
  | Some (Restrict_provider error) ->
      [ "show_provider_error:" ^ error ^ ":None" ]
  | Some (Restrict_read_only reason) ->
      [ "show_read_only_thread:" ^ reason ]
  | None -> []

(* ---- app_info.rs ---- *)

(* Orphan rules require explicit conversion functions:
   every field carries over verbatim, nested branding /
   metadata / review / screenshots convert recursively. *)
type app_branding = {
  ab_category : string option;
  ab_developer : string option;
  ab_website : string option;
  ab_privacy_policy : string option;
  ab_terms_of_service : string option;
  ab_is_discoverable_app : bool option;
}

let app_branding_from_api branding = branding

type app_review = { ar_status : string option }
let app_review_from_api review = review

type app_screenshot = {
  as_url : string option;
  as_file_id : string option;
  as_user_prompt : string option;
}

let app_screenshot_from_api screenshot = screenshot

type app_metadata = {
  am_review : app_review option;
  am_categories : string list option;
  am_sub_categories : string list option;
  am_seo_description : string option;
  am_screenshots : app_screenshot list option;
  am_developer : string option;
  am_version : string option;
  am_version_id : string option;
  am_version_notes : string option;
  am_first_party_requires_install : bool option;
  am_show_in_composer_when_unlinked : bool option;
}

let app_metadata_from_api metadata =
  { metadata with
    am_review = Option.map app_review_from_api metadata.am_review;
    am_screenshots =
      Option.map
        (List.map app_screenshot_from_api)
        metadata.am_screenshots }

type app_info = {
  ai_id : string;
  ai_name : string;
  ai_description : string option;
  ai_logo_url : string option;
  ai_logo_url_dark : string option;
  ai_icon_assets : string list option;
  ai_icon_dark_assets : string list option;
  ai_distribution_channel : string option;
  ai_branding : app_branding option;
  ai_app_metadata : app_metadata option;
  ai_labels : (string * string) list option;
  ai_install_url : string option;
  ai_is_accessible : bool;
  ai_is_enabled : bool;
  ai_plugin_display_names : string list;
}

let app_info_from_api app =
  { app with
    ai_branding = Option.map app_branding_from_api app.ai_branding;
    ai_app_metadata =
      Option.map app_metadata_from_api app.ai_app_metadata }

(* ---- app_server_session/account.rs ---- *)

type session_account = {
  sa_display : string option;
  sa_plan : string option;
  sa_requires_openai_auth : bool;
}

(* ChatGPT accounts set plan and display (plan display
   name, workspace routing); ApiKey displays bare;
   Bedrock/GCP/absent display nothing. *)
let session_account_from_response ~requires_openai_auth account =
  match account with
  | `Chatgpt (email, plan, workspace) ->
      { sa_display =
          Some
            (Printf.sprintf "ChatGpt:%s:%s:%s"
               (Option.value email ~default:"") plan workspace);
        sa_plan = Some plan;
        sa_requires_openai_auth = requires_openai_auth }
  | `Api_key ->
      { sa_display = Some "ApiKey"; sa_plan = None;
        sa_requires_openai_auth = requires_openai_auth }
  | `Bedrock | `Gcp | `None ->
      { sa_display = None; sa_plan = None;
        sa_requires_openai_auth = requires_openai_auth }

(* Cloud's account identifies the authenticated
   connection, independent of the thread's model
   provider, and cloud exposes no project config; local
   threads re-read effective config because a thread can
   override the server's non-project configuration. *)
let read_thread_account_plan ~cloud =
  if cloud then [ "read_account"; "return_response" ]
  else
    [ "read_account"; "ConfigRead_effective_config";
      "apply_thread_overrides" ]

(* The local daemon verifies its active login even if the
   default provider no longer uses OpenAI; never match an
   inactive saved account.  External logins and older
   daemons fall back to account/read ChatGPT identity.
   Both ids must be non-blank after trim. *)
let local_chatgpt_identity_plan =
  [ "AccountSessionsList:local-account-<uuid>";
    "refresh_workspace_metadata=false";
    "find_active_session_matching_active_id";
    "fallback_read_account_chatgpt_identity" ]

let local_chatgpt_identity ~user ~workspace =
  if
    Codex_markdown_table_render.trim_whitespace user <> ""
    && Codex_markdown_table_render.trim_whitespace workspace
       <> ""
  then Some (user, workspace)
  else None

(* Auth-status and rate-limit reads are single typed
   requests; rate limits pass caller request id/params
   through unchanged. *)
let read_auth_status_plan ~uuid =
  ("GetAuthStatus", uuid, true, true)

let read_rate_limits_plan ~request_id ~params =
  ("GetAccountRateLimits", request_id, params)
