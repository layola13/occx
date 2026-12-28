(* Startup submission + misalignment policy + warnings surface.
   Upstream: chatwidget/startup_submission.rs (12 residual
   declarations), chatwidget/misalignment_policy.rs (12) and
   chatwidget/warnings.rs (11) non-test bodies at 52baeae.
   Widget effects are explicit state plus ordered effect lists;
   gate order and wording follow upstream.  ococ overlap:
   tui_input composer draft and tui_dialog warning shapes
   registered only; submission/misalignment policy is codex. *)

type thread_key = { backend_id : string; thread_id : string }

(* SubmissionTarget *)
type submission_target =
  | Target_startup | Target_connecting
  | Target_cloud of thread_key | Target_cloud_task of thread_key

type draft_snapshot = {
  text : string;
  command_prefix : string option;
  text_elements : string list;
  local_images : string list;
  remote_image_urls : string list;
  mention_bindings : string list;
  pending_pastes : string list;
}

type startup_submission = {
  draft : draft_snapshot;
  target : submission_target;
}

type effect =
  | Refresh_recovery | Clear_footer_hint | Show_hint of (string * string) list
  | Cancel_submission | Clear_startup_recovery | Prepare_submission of bool
  | Handle_composer_result | Stop_realtime | Clear_input_queue
  | Finalize_turn | Refresh_pending_preview | Drain_pending_submission
  | Clear_composer_text | Set_composer_enabled of bool * string option
  | Dismiss_view of string | Show_precaution of string list
  | Show_confirmation of bool | Record_activity | Request_redraw
  | Open_warnings | Pause_animation

type widget_state = {
  submission : startup_submission option;
  blocks_direct_input : bool;
  composer_empty : bool;
  composer_pending_pastes : bool;
  cloud_connection_pending : bool;
  thread_stream_disconnected : bool;
  read_only : bool;
  cloud_login_alive : bool;
  view_backend : string option;
  thread_id : string option;
  session_configured : bool;
  model : string;
  composer_input_enabled : bool;
  protected_input : bool;
  plan_streaming : bool;
  user_turn_pending_or_running : bool;
  user_turn_pending_start : bool;
  submissions_paused : bool;
  rate_limit_recovery_pending : bool;
  recovered_queue : bool;
  unconfirmed_messages : bool;
  completion_can_yield_focus : bool;
  pending_cloud_thread : string option;
  current_draft : draft_snapshot;
}

let has_cloud_task_submission st =
  match st.submission with
  | Some { target = Target_cloud_task _; _ } -> true
  | _ -> false

let cloud_submission_pending st =
  match st.submission with
  | Some { target = Target_startup; _ } | None -> false
  | Some _ -> true

let cloud_submission_freezes_composer st =
  cloud_submission_pending st && st.completion_can_yield_focus

let startup_submission_has_protected_input ~has_active_view
    ~questions_expanded ~pending_protected_request =
  has_active_view || questions_expanded || pending_protected_request

let show_startup_submission_hint st =
  let label, cancel =
    if cloud_submission_pending st then ("Queued for Cloud", "edit/cancel")
    else ("Waiting for startup", "cancel")
  in
  Show_hint [ (label, ""); ("esc", cancel) ]

let refresh_startup_recovery _st = [ Refresh_recovery ]

let cancel_startup_submission st =
  match st.submission with
  | None -> (st, [])
  | Some _ ->
      ({ st with submission = None },
       [ Clear_footer_hint; Refresh_recovery ])

let drafts_equal a b =
  a.text = b.text
  && Option.value a.command_prefix ~default:"no-shell"
     = Option.value b.command_prefix ~default:"no-shell"
  && a.text_elements = b.text_elements
  && a.local_images = b.local_images
  && a.remote_image_urls = b.remote_image_urls
  && a.mention_bindings = b.mention_bindings
  && a.pending_pastes = b.pending_pastes

(* restore_startup_input_when_ready gate pipeline.  [pending_draft] and
   [pending_submission] are the handoff slots; restore of the draft
   itself is host work reported via [draft_restored]. *)
let restore_startup_input_when_ready st ~pending_draft ~pending_submission
    ~draft_restored =
  let had_draft = pending_draft <> None in
  let destination_has_content =
    not st.composer_empty || st.composer_pending_pastes
  in
  let pending_draft = if draft_restored then None else pending_draft in
  if st.blocks_direct_input then
    let st, effects = cancel_startup_submission st in
    (st, effects, false)
  else
    let st, effects, pending_submission =
      if had_draft && pending_draft = None && pending_submission
         && not destination_has_content
      then
        let st =
          { st with
            submission =
              Some { draft = st.current_draft; target = Target_startup } }
        in
        (st, [ show_startup_submission_hint st ], false)
      else (st, [], pending_submission)
    in
    let task = has_cloud_task_submission st in
    let waiting =
      st.cloud_connection_pending
      || (task && st.thread_stream_disconnected)
    in
    let blocked = (not waiting) && st.read_only in
    if task && ((not st.cloud_login_alive) || blocked) then
      let st, cancel_effects = cancel_startup_submission st in
      (st, effects @ cancel_effects, pending_submission)
    else if waiting then (st, effects, pending_submission)
    else
      let target_ok =
        match st.submission with
        | None -> true
        | Some { target = Target_startup; _ } -> true
        | Some { target = (Target_cloud key | Target_cloud_task key); _ } ->
            st.view_backend = Some key.backend_id
            && st.thread_id = Some key.thread_id
        | Some { target = Target_connecting; _ } -> false
      in
      if not target_ok then (st, effects, pending_submission)
      else if pending_draft <> None || not st.session_configured
              || Codex_markdown_table_render.trim_whitespace st.model = ""
              || not st.composer_input_enabled || st.protected_input
              || st.plan_streaming
              || (st.user_turn_pending_or_running && not task)
              || (task && st.user_turn_pending_start)
              || st.submissions_paused || st.rate_limit_recovery_pending
              || st.recovered_queue || st.unconfirmed_messages
      then (st, effects, pending_submission)
      else
        match st.submission with
        | None -> (st, effects @ [ Clear_startup_recovery ], pending_submission)
        | Some confirmed ->
            let st = { st with submission = None } in
            if not (drafts_equal st.current_draft confirmed.draft) then
              (st, effects @ [ Clear_footer_hint ], pending_submission)
            else
              let should_queue = confirmed.target = Target_startup in
              ( st,
                effects
                @ [ Clear_footer_hint; Prepare_submission should_queue;
                    Handle_composer_result ],
                pending_submission )

type key_kind = Press | Repeat | Release

(* handle_startup_submission_key *)
let handle_startup_submission_key st ~kind ~is_esc ~is_ctrl_c
    ~is_cursor_key ~is_submit_key =
  if st.submission = None || kind = Release then (st, [], false)
  else if has_cloud_task_submission st && is_cursor_key then (st, [], false)
  else if cloud_submission_freezes_composer st then
    if is_esc || is_ctrl_c then
      let st, effects = cancel_startup_submission st in
      (st, effects, true)
    else (st, [], true)
  else if st.protected_input then (st, [], false)
  else if is_submit_key then (st, [], true)
  else if is_esc then
    let st, effects = cancel_startup_submission st in
    (st, effects, true)
  else if not is_cursor_key then
    let st, effects = cancel_startup_submission st in
    (st, effects, false)
  else (st, [], false)

let take_cloud_handoff_confirmation st =
  match st.submission with
  | Some { target = Target_connecting; draft } ->
      ({ st with submission = None }, [ Clear_footer_hint ], Some draft)
  | _ -> (st, [], None)

let confirm_cloud_draft st draft =
  let target =
    match (st.pending_cloud_thread, st.view_backend) with
    | Some id, Some owner ->
        Target_cloud_task { backend_id = owner; thread_id = id }
    | _ -> Target_connecting
  in
  let st = { st with submission = Some { draft; target } } in
  (st, [ show_startup_submission_hint st ])

let bind_cloud_submission_destination st key =
  match st.submission with
  | Some ({ target = Target_connecting; _ } as pending) ->
      { st with submission = Some { pending with target = Target_cloud key } }
  | _ -> st

(* ---- chatwidget/misalignment_policy.rs ---- *)

let precaution_view = "misalignment_precaution"

type misalignment_details = {
  detailed_explanation : string option;
  steer_message : string option;
}

type misalignment_review = {
  review_thread_id : string;
  review_turn_id : string;
  details : misalignment_details;
  identity : int;
}

let continuation_message review =
  match review.details.steer_message with
  | Some message
    when Codex_markdown_table_render.trim_whitespace message <> "" && String.length message <= 1024 ->
      Some message
  | _ -> None

type misalignment_violation = {
  violation_turn_id : string option;
  review : misalignment_review option;
  retired_voice : bool;
}

type misalignment_turn_source = Server_notification | Acknowledged_continuation

let misalignment_policy_title = "Chat stopped as a precaution"
let misalignment_policy_description =
  "We couldn\xe2\x80\x99t confirm the agent was acting safely and following your instructions. To continue working, start or resume another chat."

type app_command =
  | Interrupt | Realtime_conversation_stop | Clean_background_terminals
  | Override_turn_context | Reload_user_config | List_skills
  | Set_thread_name | Other_command

let rejects_misalignment_policy_op violation op =
  violation <> None
  && (match op with
      | Interrupt | Realtime_conversation_stop | Clean_background_terminals
      | Override_turn_context | Reload_user_config | List_skills
      | Set_thread_name -> false
      | Other_command -> true)

(* on_misalignment_error *)
let on_misalignment_error ~current ~last_turn_id ~thread_id ~turn_id ~details
    ~realtime_running =
  let stale_turn =
    match (turn_id, last_turn_id) with
    | Some turn, Some latest -> turn <> latest
    | _ -> false
  in
  if stale_turn then (current, [])
  else
    let missing_details = details = None in
    let details =
      match details with
      | Some d ->
          (match d.detailed_explanation with
           | Some text
             when Codex_markdown_table_render.trim_whitespace text <> ""
                  && String.length text <= 64 * 1024 -> Some d
           | _ -> None)
      | None -> None
    in
    let duplicate =
      match current with
      | Some violation ->
          violation.violation_turn_id = None
          || (violation.violation_turn_id = turn_id
              && (missing_details
                  || Option.map (fun r -> r.details) violation.review
                     = details))
      | None -> false
    in
    if duplicate then (current, [])
    else
      let review =
        match (thread_id, turn_id, details) with
        | Some tid, Some turn, Some details ->
            Some
              { review_thread_id = tid; review_turn_id = turn; details;
                identity = 0 }
        | _ -> None
      in
      let violation =
        { violation_turn_id = turn_id; review;
          retired_voice = realtime_running }
      in
      ( Some violation,
        (if realtime_running then [ Stop_realtime ] else [])
        @ [ Clear_input_queue; Finalize_turn; Refresh_pending_preview;
            Drain_pending_submission; Clear_composer_text;
            Set_composer_enabled (false, Some misalignment_policy_title);
            Dismiss_view precaution_view;
            Show_precaution
              ((if review <> None then [ "Review findings" ] else [])
               @ [ "Agent command center"; "New chat";
                   "Resume another chat" ]) ] )

let on_misalignment_policy_violation ~current ~last_turn_id ~thread_id
    ~realtime_running =
  on_misalignment_error ~current ~last_turn_id ~thread_id ~turn_id:None
    ~details:None ~realtime_running

let is_current_misalignment_review ~violation ~thread_id ~last_turn_id review
    =
  let current_identity =
    match violation with
    | Some { review = Some current; _ } -> Some current.identity
    | _ -> None
  in
  thread_id = Some review.review_thread_id
  && (match last_turn_id with
      | None -> true
      | Some id -> id = review.review_turn_id)
  && current_identity = Some review.identity

let show_misalignment_review_confirmation ~violation ~thread_id ~last_turn_id
    review =
  if not
       (is_current_misalignment_review ~violation ~thread_id ~last_turn_id
          review)
  then []
  else
    [ Dismiss_view precaution_view;
      Show_confirmation (continuation_message review <> None) ]

let clear_misalignment_for_new_turn violation ~turn_id ~source =
  match violation with
  | Some v
    when (match v.violation_turn_id with
          | Some id -> id <> turn_id
          | None -> false)
         && ((not v.retired_voice) || source = Acknowledged_continuation) ->
      (None,
       [ Dismiss_view precaution_view; Set_composer_enabled (true, None) ])
  | _ -> (violation, [])

(* ---- chatwidget/warnings.rs ---- *)

let fallback_model_metadata_warning_prefix = "Model metadata for `"
let fallback_model_metadata_warning_suffix =
  "` not found. Defaulting to fallback metadata; this can degrade performance and cause issues."

type warning_id =
  | Warning_message of string | Warning_mcp_server of string
  | Warning_statusline_discovery of string

type warning_entry = {
  id : warning_id;
  source : string;
  details : string;
}

type warning_display_state = {
  count : int;
  discovery : warning_entry option;
  startup_complete : bool;
  startup_config_warnings : string list;
  fallback_model_metadata_slugs : string list;
  dismissed : (warning_id * string) list;
  transcript_id : int;
  synced_cells : int list option;
}

let warning_display_state_default =
  { count = 0; discovery = None; startup_complete = false;
    startup_config_warnings = []; fallback_model_metadata_slugs = [];
    dismissed = []; transcript_id = 0; synced_cells = None }

let visible_entries state cells =
  let entries =
    cells @ (match state.discovery with Some e -> [ e ] | None -> [])
  in
  List.filter
    (fun entry -> List.assoc_opt entry.id state.dismissed <> Some entry.details)
    entries

let strip_prefix_suffix message prefix suffix =
  let lm = String.length message in
  let lp = String.length prefix and ls = String.length suffix in
  if lm >= lp + ls && String.sub message 0 lp = prefix
     && String.sub message (lm - ls) ls = suffix
  then Some (String.sub message lp (lm - lp - ls))
  else None

let fallback_model_metadata_warning_slug message =
  strip_prefix_suffix message fallback_model_metadata_warning_prefix
    fallback_model_metadata_warning_suffix

let should_display state message =
  if List.mem message state.startup_config_warnings then (state, false)
  else
    match fallback_model_metadata_warning_slug message with
    | None -> (state, true)
    | Some slug ->
        if List.mem slug state.fallback_model_metadata_slugs then
          (state, false)
        else
          ( { state with
              fallback_model_metadata_slugs =
                slug :: state.fallback_model_metadata_slugs },
            true )

type rect = { x : int; y : int; width : int; height : int }

let take_warning_body view =
  match view with
  | Some (area, layout, offset) -> Some (area, layout, offset)
  | None -> None

let record_warning_activity _now_ms = [ Record_activity ]

let set_statusline_discovery_warning state scan details =
  let discovery =
    Option.map
      (fun details ->
        { id = Warning_statusline_discovery scan;
          source = "Status line provider discovery"; details })
      details
  in
  ({ state with discovery; synced_cells = None }, [ Request_redraw ])

let warning_notice_at area column row =
  match area with
  | Some r
    when column >= r.x && column < r.x + r.width && row >= r.y
         && row < r.y + r.height -> Some r
  | _ -> None

type warning_event =
  | Event_key of key_kind * bool (* is plain k *)
  | Event_mouse_scroll of bool (* consumed by view *)
  | Event_mouse_left_down of int * int
  | Event_other

(* handle_warning_event; returns (suppress_repeat, effects, handled). *)
let handle_warning_event ~suppress_repeat ~warnings_active ~notice_area event
    =
  match event with
  | Event_key (kind, is_k) when suppress_repeat ->
      if kind = Repeat && is_k then (true, [], true)
      else (false, [], false)
  | Event_key (kind, _) when warnings_active && kind <> Release ->
      (suppress_repeat, [ Record_activity ], false)
  | Event_mouse_scroll true ->
      (suppress_repeat, [ Record_activity; Request_redraw ], true)
  | Event_mouse_left_down (column, row)
    when warning_notice_at notice_area column row <> None ->
      (suppress_repeat, [ Open_warnings ], true)
  | _ -> (suppress_repeat, [], false)
