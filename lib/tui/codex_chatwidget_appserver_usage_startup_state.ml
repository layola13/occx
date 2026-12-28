(* Chatwidget app-server / usage / startup-submission
   state semantics.  Upstream: chatwidget/tests/
   app_server.rs, usage.rs, startup_submission_tests.rs
   at 52baeae.  Host effects are returned as decisions;
   guard order is upstream's, fail-closed first: invalid
   install/elicitation URLs are declined, safety retry
   never enables Daybreak nor fires in a side
   conversation, reset redemption is idempotent and
   cannot be dismissed in flight, account change
   invalidates pending reset requests, and a confirmed
   startup draft submits exactly once only when session,
   model, destination and protected view all allow it.
   ococ overlap registered only; no replacement. *)

(* ---- app_server: session / provider / permissions ---- *)

let header_display_name ~slug ~catalog_display_name =
  match catalog_display_name with
  | Some name when name <> "" -> name
  | _ -> slug

(* Display name never rewrites the running model slug. *)
let current_model_after_header ~slug ~catalog_display_name:_ = slug

type permission_status = Known of string | Unknown

(* Permission status follows the displayed thread; an
   update for another thread is ignored, and a read-only
   history thread without confirmed permissions is
   unknown rather than inheriting the previous thread. *)
let permission_status_for ~displayed_thread ~status_thread
    ~confirmed =
  if displayed_thread <> status_thread then Unknown
  else match confirmed with Some s -> Known s | None -> Unknown

let daybreak_eligible ~has_chatgpt_account ~feature_enabled
    ~provider_capabilities_cyber =
  has_chatgpt_account && feature_enabled
  && provider_capabilities_cyber

(* Status shows the server provider id, never the local
   base URL or workspace; status line is provider only,
   or profile + provider when a profile is active. *)
let provider_status_line ~profile ~provider_id =
  match profile with
  | None -> Some ("provider: " ^ provider_id)
  | Some p -> Some ("profile: " ^ p ^ " · provider: " ^ provider_id)

let provider_status_shows_local_url = false
let provider_status_shows_workspace = false

(* ---- app_server: safety buffering ---- *)

let safety_header_text =
  Codex_safety_buffering_state.safety_buffering_header_text

let safety_learn_more_url =
  Codex_safety_buffering_state.safety_buffering_learn_more_url

let safety_retry_offered ~show_buffering_ui ~faster_model
    ~side_conversation ~requires_daybreak ~daybreak_enabled
    ~response_started ~turn_completed ~replay =
  show_buffering_ui && faster_model <> None
  && not side_conversation
  && ((not requires_daybreak) || daybreak_enabled)
  && not response_started && not turn_completed && not replay

let safety_status_shown ~show_buffering_ui ~stale_turn ~replay
    ~response_started =
  show_buffering_ui && not stale_turn && not replay
  && not response_started

type safety_confirmation_close =
  | Keep_waiting
  | Turn_completed
  | Response_started
  | Hidden_update

(* Keep-waiting (Enter on wait / Esc) closes only the
   confirmation; retry stays available.  Completion,
   response start and a hidden update retire it. *)
let safety_can_retry_after = function
  | Keep_waiting -> true
  | Turn_completed | Response_started | Hidden_update -> false

let safety_confirmation_reopens_after_completion = false
let safety_retry_enables_daybreak = false
let safety_retry_waits_for_confirmation = true

(* ---- app_server: URL elicitation fail-closed ---- *)

type elicitation_decision = Open_url of string | Decline

let install_url_decision url =
  match
    Codex_app_link_view.validate_external_url
      ~require_chatgpt_host:false url
  with
  | Some url -> Open_url url
  | None -> Decline

let url_elicitation_decision url = install_url_decision url

(* ---- app_server: workspace / thread settings ---- *)

type environments =
  | Sole_executor of string
  | Legacy_none of string
  | Empty of string

(* Sole executor cwd wins; legacy None keeps the last
   executor cwd; an explicit empty list falls back to
   the host cwd. *)
let statusline_workspace_cwd = function
  | Sole_executor cwd -> cwd
  | Legacy_none cwd -> cwd
  | Empty host -> host

(* Only the local workspace is abbreviated (~); a remote
   executor path is shown raw. *)
let workspace_display ~is_local ~raw ~abbreviated =
  if is_local then abbreviated else raw

let thread_settings_applies ~displayed_thread ~update_thread =
  displayed_thread = update_thread

let thread_settings_renders_transcript = false
let thread_settings_invalidates_connector_scope = true
let thread_settings_clears_mention_snapshot = true

(* Replay restores effort without animating and without
   touching confirmed permissions; a live change applies
   immediately (outgoing label may still render). *)
let replay_effort_animates = false
let replay_touches_confirmed_permissions = false

(* Plan-mode settings preserve the stored default mode;
   leaving plan restores default model/effort. *)
let plan_preserves_default_settings = true

let collab_spawn_label ~model ~effort =
  match effort with
  | Some e -> model ^ " " ^ e
  | None -> model

(* ---- app_server: live items / history ---- *)

(* A completed live item already rendered locally is not
   inserted again; unsupported media is omitted. *)
let live_item_inserts ~already_rendered = not already_rendered
let unsupported_media_rendered = false

let turn_completed_clears_working ~answer_item_seen:_ = true
let working_header = "Working"
let turn_started_sets_feedback_turn_id = true

type warning_kind =
  | Plain_warning
  | Guardian_warning
  | Strict_review_required
  | Config_warning
  | Sqlite_recovery
  | Sqlite_log_write
  | Model_verification

let warning_history_cells = function
  | Plain_warning | Guardian_warning | Strict_review_required
  | Config_warning | Sqlite_recovery | Sqlite_log_write
  | Model_verification -> 1

(* Strict review preserves the active command and the
   running task. *)
let strict_review_preserves_active_command = true
let strict_review_keeps_task_running = true

(* Startup config warnings are shown once, not repeated
   per thread; dismissing the panel returns the viewed
   diagnostics. *)
let startup_config_warning_repeated_per_thread = false

let file_change_preserves_changes = true
let file_change_replay_matches_live = true

(* Command execution strips the shell wrapper
   (/bin/zsh -lc ...) before rendering. *)
let strip_shell_wrapper command =
  let prefixes = [ "/bin/zsh -lc "; "/bin/bash -lc "; "bash -lc " ] in
  let rec go = function
    | [] -> command
    | p :: rest ->
        let n = String.length p in
        if String.length command >= n
           && String.sub command 0 n = p
        then String.sub command n (String.length command - n)
        else go rest
  in
  go prefixes

let sub_agent_activity_renders_once = true
let collab_wait_renders_history = true

(* Failed turn: one error cell, no duplicate; streamed
   answer is consolidated, dropped deltas repaired. *)
let failed_turn_error_cells = 1
let failed_turn_duplicates_error = false
let completion_repairs_dropped_deltas = true
let interleaved_flush_repairs_mismatch = true

(* Stream recovery restores the previous status header;
   reconnecting header carries attempt count and reason,
   goal status is cleared, then Working resumes. *)
let reconnecting_header ~attempt ~max_attempts =
  Printf.sprintf "Reconnecting... %d/%d" attempt max_attempts

let stream_recovery_restores_header = true
let stream_recovery_clears_goal = true

type turn_error_notice =
  | Upstream_message of string
  | Overloaded
  | Cyber_policy
  | Safety_access
  | Model_verification_notice

let error_notice_text = function
  | Upstream_message msg -> msg
  | Overloaded -> "■ Codex is currently experiencing high load."
  | Cyber_policy ->
      "This content can’t be shown. We take extra care with \
       some cybersecurity requests."
  | Safety_access ->
      "This content can't be shown. This request involves \
       biological research."
  | Model_verification_notice ->
      "multiple flags for possible cybersecurity risk; extra \
       safety checks are on. Trusted Access for Cyber: \
       https://chatgpt.com/cyber"

let error_stops_task_running = true
let cyber_notice_shows_server_fallback = false

(* ---- app_server: thread name / exit / discovery ---- *)

let thread_name_update_applies ~displayed_thread ~update_thread
    ~valid =
  valid && displayed_thread = update_thread

let manual_thread_name_visible_before_notification = true
let automatic_thread_name_renders_history = false

let thread_name_suggestion_shown ~matching_thread
    ~matching_request =
  matching_thread && matching_request

type exit_mode = Immediate | Shutdown_first

let thread_closed_exit = Immediate

(* Permission discovery invalidates on thread settings
   and re-runs against the updated cwd. *)
let permission_discovery_invalidates_on_settings = true

(* ---- usage: menu ---- *)

type usage_entry = Analytics | Redeem_reset

let usage_menu_first_entry ~hidden_member_usage =
  if hidden_member_usage then Redeem_reset else Analytics

let analytics_disabled_without_local_server ~has_local_app_server =
  not has_local_app_server

let analytics_disabled_description = "Requires a local app server"

let hidden_member_usage_url = None
let hidden_member_status_refreshes_rate_limits = true

(* Reset entry: unknown count can check availability;
   known zero is disabled (None available); known
   positive opens the reset flow.  Workspace accounts
   can check too. *)
type reset_entry_state = Check_availability | None_available
  | Available of int

let reset_entry_state = function
  | None -> Check_availability
  | Some 0 -> None_available
  | Some n -> Available n

let reset_entry_opens_flow = function
  | Check_availability | Available _ -> true
  | None_available -> false

let usage_menu_refresh_request_id ~prior_requests =
  prior_requests + 1

(* A failed menu refresh preserves the known zero; an
   account update invalidates an in-flight menu refresh
   even when visible state is unchanged. *)
let menu_refresh_failure_preserves_known_zero = true
let account_update_invalidates_menu_refresh = true

(* ---- usage: reset credits ---- *)

type reset_credit_option = {
  credit_id : string option;
  name : string;
  detail : string option;
  description : string;
}

(* Generic copy when backend copy is missing, including
   unknown future reset types. *)
let generic_reset_option ~credit_id ~expires_detail =
  { credit_id = Some credit_id;
    name = "Full reset";
    detail =
      Some
        (match expires_detail with
         | Some d -> d
         | None -> "Does not expire");
    description = "Reset your current usage limits" }

let backend_copy_option ~credit_id ~title ~detail ~description =
  { credit_id = Some credit_id; name = title; detail;
    description }

(* Picker sorts soonest expiry first; non-expiring last;
   every row stays reachable by navigation. *)
let sort_reset_credits credits =
  List.sort
    (fun (_, a) (_, b) ->
      match (a, b) with
      | Some x, Some y -> compare x y
      | Some _, None -> -1
      | None, Some _ -> 1
      | None, None -> 0)
    credits

type consume_outcome =
  | Reset_done
  | Already_redeemed
  | Nothing_to_reset
  | No_credit
  | Consume_error of string

(* Reset and AlreadyRedeemed are success (idempotent);
   NothingToReset / NoCredit / transport error are not. *)
let consume_is_success = function
  | Reset_done | Already_redeemed -> true
  | Nothing_to_reset | No_credit | Consume_error _ -> false

let no_credit_message = "That reset is no longer available."
let no_credit_clears_available_count = true
let nothing_to_reset_keeps_popup_dismissable = true

let resets_available_text n =
  Printf.sprintf "%d usage limit resets available." n

let usage_reset_left_text n =
  if n = 1 then "Usage reset. You have 1 usage limit reset left."
  else
    Printf.sprintf "Usage reset. You have %d usage limit resets left."
      n

(* Confirmation: No / Esc return to the picker unchanged;
   only one pending confirmation at a time. *)
type confirmation_action = Confirm_yes | Confirm_no | Confirm_esc

let confirmation_returns_to_picker = function
  | Confirm_no | Confirm_esc -> true
  | Confirm_yes -> false

let max_pending_confirmations = 1

(* Consumption starts only for the confirmed idempotency
   key, exactly once; a retry reuses the same key and
   credit id. *)
let consumption_starts ~confirmed_key ~presented_key
    ~already_started =
  confirmed_key = presented_key && not already_started

let retry_reuses_idempotency_key = true

(* In-flight redemption cannot be dismissed (Using a
   reset... / Refreshing...), but Ctrl-C still quits. *)
let redemption_dismissable_while_in_flight = false
let redemption_ctrl_c_quits = true
let using_reset_text = "Using a reset..."
let refreshing_text = "Refreshing..."

(* Failed post-consume refresh drops the stale count:
   menu falls back to Check availability. *)
let post_consume_refresh_failure_clears_count = true

(* Account change invalidates pending load/confirmation/
   consumption; clearing a pending hint does not disturb
   an in-flight redemption.  Results update a popup
   beneath an overlay without stealing focus. *)
let account_change_invalidates_pending_reset = true
let clearing_hint_preserves_redemption = true
let result_updates_beneath_overlay = true
let account_change_dismisses_beneath_overlay = true

(* ---- usage: startup hint ---- *)

let startup_hint_shown ~available_count ~flow_opened
    ~redemption_started =
  available_count > 0 && not flow_opened
  && not redemption_started

let opening_flow_invalidates_startup_hint = true
let redemption_clears_deferred_hint = true
let hint_waits_for_active_output = true
let workspace_account_hint_shown = true

(* ---- startup submission ---- *)

let host_switch_preserves_buffered_typing ~draft ~typed =
  draft ^ typed

(* Initial prompt submits exactly once, is recorded for
   local recall ahead of cross-session history, and a
   slash prompt recalls with a leading space so it is
   not re-dispatched.  A rejected initial prompt is not
   recorded. *)
let initial_prompt_submits_once = true
let initial_recall_precedes_shared_history = true
let shared_history_lookup_after_local ~local_remaining =
  local_remaining = 0

let recalled_initial_text prompt =
  if String.length prompt > 0 && prompt.[0] = '/' then " " ^ prompt
  else prompt

let rejected_initial_recorded_in_recall = false
let queued_initial_recalled_once_after_dispatch = true

(* Image preparation preserves recall metadata: text,
   elements, local image placeholder/path, no pending
   pastes; recalled image resubmits as an image item. *)
let image_recall_preserves_metadata = true
let recalled_image_resubmits_as_image = true

type startup_gate = {
  has_session : bool;
  model_nonempty : bool;
  protected_view_open : bool;
  parent_owned : bool;
  disconnected : bool;
  edited : bool;
  merged_destination : bool;
  destination_matches : bool;
}

type startup_decision =
  | Submit_once
  | Wait_for_ready
  | Cancel_keep_draft

(* Fail-closed: edit/disconnect/parent-owned/merged
   destination cancels without losing the draft; missing
   session/model/destination or a protected view waits;
   only all-clear submits, exactly once. *)
let startup_decision g =
  if g.edited || g.disconnected || g.parent_owned
     || g.merged_destination
  then Cancel_keep_draft
  else if
    (not g.has_session) || not g.model_nonempty
    || g.protected_view_open || not g.destination_matches
  then Wait_for_ready
  else Submit_once

let startup_escape_cancels_without_submitting = true
let startup_draft_preserved_on_cancel = true
let voice_shortcut_cancels_before_dispatch = true
let connecting_task_steers_once_after_admission = true
let cloud_pending_waits_for_destination = true
let cloud_protected_input_not_bypassed = true
let cloud_rejected_restores_prompt = true

(* Paste provenance: a bare bang paste stays a shell
   command on manual Enter; leading-space / oversized
   pastes submit as literal text, trimmed. *)
type paste_submission = Shell_command of string
  | Literal_text of string

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\t')
  do incr i done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\n' || s.[!j] = '\t')
  do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let paste_submission payload =
  if String.length payload > 0 && payload.[0] = '!'
     && String.length payload < 100
  then
    Shell_command
      (trim (String.sub payload 1 (String.length payload - 1)))
  else Literal_text (trim payload)

let merged_destination_text ~existing ~startup =
  existing ^ "\n" ^ startup
