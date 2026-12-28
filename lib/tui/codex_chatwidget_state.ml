(* ChatWidget small-state depth (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/chatwidget/{activity_groups,
   activity_presentation,clipboard,cloud_plugins,compaction,
   completion,config_panel,connector_mentions,copy_picker,
   dynamic_activity,empty_state_policy,exec_state,
   gateway_organization_notice,goal_menu,goal_status,
   hook_lifecycle,hooks,ide_context,image_submission,
   input_queue,input_receipts,keymap_picker,luna_reserve_
   model,luna_reserve_return,mcp_startup,misalignment_policy,
   model_command,notifications,permission_discovery,
   permission_shortcuts,plan_implementation,protocol_
   requests,provider_error,read_only,realtime/{failure_
   metrics,session_lock,transcript_replay},realtime_
   navigation,recap,reset_credits,review,review_popups,
   safety_recourse,safety_recourse/metadata,security_setup,
   service_tiers,session_header,session_model_selection,
   settings_popups,side,slash_command_args,startup_
   submission,status_state,status_surface_commands,status_
   view/navigation,statusline_reader/resource,statusline_
   state/{account,usage},transcript,transcript_export,
   tui_mode_picker,turn_lifecycle,usage_history,warnings,
   working_directory}.rs at 52baeae.
   ococ reuse: lib/mini.ml/mini_live.ml turn loop + footer,
   lib/permission.ml hybrid gate interaction; chatwidget
   semantics/wording below are codex. *)

(* ---- activity_groups.rs / activity_presentation.rs /
        dynamic_activity.rs ---- *)
type activity_presentation = {
  expanded : bool;
  auxiliary_lines : string list;
}

let activity_auxiliary_lines p width =
  if p.expanded then
    List.map (fun l -> Codex_text.truncate_to_width l width)
      p.auxiliary_lines
  else []

(* Prepending older exploration history returns the
   (old,new) call counts for position shifting. *)
let prepend_exploration_counts ~older_calls ~current_calls =
  (older_calls, older_calls + current_calls)

(* ---- clipboard.rs ---- *)
let image_paste_repeat_window_ms = 250

type clipboard_paste_context =
  | Paste_composer
  | Paste_empty
  | Paste_draft_handoff

type pending_copy =
  | Copy_message of int * string
  | Copy_selection of int

let copy_result_message ~label = function
  | Ok () -> Printf.sprintf "Sent %s · try pasting" label
  | Error e -> "Copy failed: " ^ e

let paste_image_error_message e = "Failed to paste image: " ^ e

(* Repeat image-paste keys inside the window are one job. *)
let image_paste_is_repeat ~last_ms ~now_ms =
  now_ms - last_ms < image_paste_repeat_window_ms

(* ---- cloud_plugins.rs ---- *)
let cloud_plugins_view_id = "cloud-plugins"
let cloud_plugins_loading_view_id = "cloud-plugins-loading"

let cloud_plugins_signin_changed =
  "Your ChatGPT sign-in changed. Reopen Cloud to load plugins."

let cloud_plugins_title = "Cloud plugins"

(* ---- compaction.rs ---- *)
let compaction_header = "Compacting context"
let compaction_details = "Making room to continue."

type active_compaction = { compaction_id : string;
                           started_at_ms : int }

let compaction_status_line elapsed_ms =
  Printf.sprintf "%s · %s" compaction_header
    (Codex_text.format_elapsed (elapsed_ms / 1000))

let compaction_done_line elapsed_seconds =
  if elapsed_seconds <= 0 then "Context compacted"
  else
    Printf.sprintf "Context compacted · %s"
      (Codex_text.format_elapsed elapsed_seconds)

(* ---- completion.rs ---- *)
(* Final separator emitted once per completed turn. *)
let should_emit_separator ~already_rendered ~turn_id =
  not (List.mem turn_id already_rendered)

(* ---- config_panel.rs ---- *)
let reasoning_summary_unavailable =
  "Reasoning summary is unavailable."

let config_reconnect_note =
  "Reconnect or update the connected server to change this setting"

type config_panel_status = Panel_open | Panel_closed
  | Panel_transitioning

(* ---- connector_mentions.rs ---- *)
let connector_mentions_refresh_error e =
  "failed to refresh installed app mentions: " ^ e

(* ---- copy_picker.rs ---- *)
let copy_picker_options =
  [ "Whole response"; "Code block"; "Blockquote" ]

let copy_picker_title = "Copy to clipboard"

(* ---- empty_state_policy.rs ---- *)
let chat_empty_state_visible ~has_history ~has_active_cell
    ~popup_open =
  (not has_history) && (not has_active_cell) && not popup_open

(* ---- exec_state.rs ---- *)
let max_recent_chunks = 3

type running_command = {
  command : string list;
  ends_with_turn : bool;
}

type unified_exec_summary = {
  summary_key : string;
  summary_call_id : string;
  command_display : string;
  recent_chunks : string list;
}

let push_recent_chunk summary chunk =
  let chunks = summary.recent_chunks @ [ chunk ] in
  let n = List.length chunks in
  {
    summary with
    recent_chunks =
      if n <= max_recent_chunks then chunks
      else List.filteri (fun i _ -> i >= n - max_recent_chunks) chunks;
  }

type unified_exec_wait = { wait_command_display : string }

(* ---- gateway_organization_notice.rs ---- *)
let gateway_org_view_id = "gateway-organization-announcement"
let gateway_org_title = "Organization announcement"
let gateway_org_read_full = "Read full announcement"

(* ---- goal_menu.rs / goal_status.rs ---- *)
type goal_status = Goal_active | Goal_paused | Goal_complete
  | Goal_blocked

let goal_status_label = function
  | Goal_active -> "active"
  | Goal_paused -> "paused"
  | Goal_complete -> "complete"
  | Goal_blocked -> "blocked"

let goal_summary_lines ~objective ~status =
  [
    Printf.sprintf "Goal: %s" objective;
    "Status: " ^ goal_status_label status;
  ]

let goal_resume_prompt = "Resume paused goal?"
let goal_resume_yes = "Resume goal"
let goal_resume_yes_detail =
  "Mark it active and continue when idle"
let goal_resume_no = "Leave paused"
let goal_edit_title = "Edit goal"
let goal_edit_prompt = "Type a goal objective and press Enter"

type goal_usage = {
  token_budget : int option;
  tokens_used : int;
  elapsed_seconds : int;
}

let active_goal_usage u =
  match u.token_budget with
  | Some budget ->
      Printf.sprintf "%s / %s"
        (Codex_status_card.format_tokens_compact u.tokens_used)
        (Codex_status_card.format_tokens_compact budget)
  | None -> Codex_text.format_elapsed u.elapsed_seconds

let stopped_goal_budget_usage u =
  match u.token_budget with
  | Some budget ->
      Some
        (Printf.sprintf "%s / %s tokens"
           (Codex_status_card.format_tokens_compact u.tokens_used)
           (Codex_status_card.format_tokens_compact budget))
  | None -> None

let completed_goal_usage u =
  Printf.sprintf "%s tokens · %s"
    (Codex_status_card.format_tokens_compact u.tokens_used)
    (Codex_text.format_elapsed u.elapsed_seconds)

(* ---- hook_lifecycle.rs / hooks.rs ---- *)
type hook_lifecycle = {
  active_hook_cell : bool;
  completed_pending_flush : int;
}

let hook_should_finish l =
  l.active_hook_cell && l.completed_pending_flush = 0

let hooks_load_error e = "Failed to load hooks: " ^ e

(* ---- ide_context.rs ---- *)
type ide_context_state = {
  enabled : bool;
  prompt_fetch_warned : bool;
}

let ide_usage = "Usage: /ide [on|off|status]"

let ide_command state arg =
  match arg with
  | "on" ->
      ( { state with enabled = true },
        "IDE context is on. Future messages will include your current IDE selection and open tabs." )
  | "off" -> ({ state with enabled = false }, "IDE context is off.")
  | "status" ->
      ( state,
        if state.enabled then "IDE context is on."
        else "IDE context is off." )
  | "" -> (state, ide_usage)
  | _ -> (state, ide_usage)

let ide_skipped_message =
  "IDE context was skipped for this message."

(* ---- image_submission.rs ---- *)
let max_image_bytes = 32 * 1024 * 1024

let image_transport_error =
  "image attachments exceed the 32 MiB transport limit"

let validate_image_bytes total =
  if total > max_image_bytes then Error image_transport_error
  else Ok ()

type pending_image_submission = {
  submission_id : string;
  message : string;
  cancelled : bool;
}

(* ---- input_queue.rs / input_receipts.rs ---- *)
type pending_input_preview = {
  queued_messages : string list;
  pending_steers : string list;
  rejected_steers : string list;
}

type queued_message = {
  client_id : string;
  text : string;
  confirmed : bool;
}

type input_queue = {
  queued : queued_message list;
  submissions_paused : bool;
}

let queue_enqueue q msg = { q with queued = q.queued @ [ msg ] }

let queue_take q client_id =
  match List.find_opt (fun m -> m.client_id = client_id) q.queued with
  | None -> (q, None)
  | Some msg ->
      ( {
          q with
          queued =
            List.filter (fun m -> m.client_id <> client_id) q.queued;
        },
        Some msg )

let queue_has_unconfirmed q =
  List.exists (fun m -> not m.confirmed) q.queued

let queue_has_queued_followup q = q.queued <> []

let queue_preview q =
  {
    queued_messages = List.map (fun m -> m.text) q.queued;
    pending_steers = [];
    rejected_steers = [];
  }

(* Rejected steer returns to the composer for editing. *)
let restore_rejected_message ~composer_text ~message =
  if composer_text = "" then message
  else composer_text ^ "\n" ^ message

(* ---- keymap_picker.rs ---- *)
let keymap_invalid_config e =
  Printf.sprintf "Invalid `tui.keymap` configuration: %s" e

(* ---- luna_reserve_model.rs / luna_reserve_return.rs ---- *)
let luna_unavailable =
  "Luna model settings are unavailable; please try /model again in a moment."

let luna_other_models_note =
  "Other models return when ordinary usage is available again."

type reserve_return_model = {
  account_id : string;
  model : string;
  effort : string option;
}

(* ---- mcp_startup.rs ---- *)
let mcp_startup_single_header_prefix = "Booting MCP server:"
let mcp_startup_multi_header_prefix = "Starting MCP servers"

type mcp_startup_status =
  | Mcp_starting
  | Mcp_ready
  | Mcp_failed
  | Mcp_cancelled

let mcp_startup_header servers =
  match servers with
  | [ one ] -> mcp_startup_single_header_prefix ^ " " ^ one
  | many ->
      Printf.sprintf "%s (%d)" mcp_startup_multi_header_prefix
        (List.length many)

let mcp_startup_interrupted servers =
  Printf.sprintf
    "MCP startup interrupted. The following servers were not initialized: %s"
    (String.concat ", " servers)

let mcp_startup_incomplete failed =
  Printf.sprintf "MCP startup incomplete (failed: %s)"
    (String.concat ", " failed)

(* ---- misalignment_policy.rs ---- *)
let misalignment_precaution_view = "misalignment_precaution"
let misalignment_title = "Chat stopped as a precaution"

let misalignment_description =
  "We couldn’t confirm the agent was acting safely and following your instructions"

let misalignment_choices =
  [
    "New chat"; "Resume another chat"; "Review findings";
    "Agent command center";
  ]

type misalignment_review = { thread_id : string; turn_id : string }

(* ---- model_command.rs ---- *)
type model_command_args = {
  arg_model : string option;
  arg_effort : string option;
  arg_speed : string option;
}

(* Parse --reasoning=<level> / --speed=<tier> / bare model. *)
let parse_model_command_args args =
  let rec go acc = function
    | [] -> Ok acc
    | word :: rest ->
        if String.length word > 12
           && String.sub word 0 12 = "--reasoning="
        then
          go
            {
              acc with
              arg_effort =
                Some (String.sub word 12 (String.length word - 12));
            }
            rest
        else if String.length word > 8
                && String.sub word 0 8 = "--speed="
        then
          go
            {
              acc with
              arg_speed =
                Some (String.sub word 8 (String.length word - 8));
            }
            rest
        else if String.length word >= 2 && String.sub word 0 2 = "--"
        then
          Error
            (Printf.sprintf
               "Unexpected argument '%s'. Use '--reasoning=<level>' or '--speed=<tier>'."
               word)
        else go { acc with arg_model = Some word } rest
  in
  go { arg_model = None; arg_effort = None; arg_speed = None } args

let reasoning_unavailable ~effort ~model ~available =
  Printf.sprintf
    "Reasoning level '%s' is unavailable for %s. Available: %s."
    effort model (String.concat ", " available)

(* ---- notifications.rs ---- *)
let agent_notification_preview_graphemes = 200

type notification =
  | Agent_turn_complete
  | Exec_approval_requested of string
  | Edit_approval_requested of string
  | Elicitation_requested of string
  | Plan_mode_prompt of string
  | Async_question of string

let notification_message = function
  | Agent_turn_complete -> "Agent turn complete"
  | Exec_approval_requested subject ->
      "Approval requested: " ^ subject
  | Edit_approval_requested subject ->
      "Codex wants to edit " ^ subject
  | Elicitation_requested server ->
      "Approval requested by " ^ server
  | Plan_mode_prompt title -> "Plan mode prompt: " ^ title
  | Async_question title -> "Question: " ^ title

let notification_kind_name = function
  | Agent_turn_complete -> "agent-turn-complete"
  | Exec_approval_requested _ -> "exec-approval-requested"
  | Edit_approval_requested _ -> "edit-approval-requested"
  | Elicitation_requested _ -> "elicitation-requested"
  | Plan_mode_prompt _ -> "plan-mode-prompt"
  | Async_question _ -> "async-question"

(* Preview truncated to 200 graphemes (approx: codepoints). *)
let notification_preview text =
  let cps = Codex_text.codepoints text in
  if List.length cps <= agent_notification_preview_graphemes then text
  else
    Codex_text.truncate_to_width text
      agent_notification_preview_graphemes
    ^ "…"

(* ---- permission_discovery.rs / permission_shortcuts.rs ---- *)
let permission_profiles_view_id = "permission-profiles"

type permission_profile_args = {
  profile_id : string;
  approval_policy : string option;
  reviewer : string option;
}

let parse_reviewer = function
  | "user" -> Ok "user"
  | "auto_review" -> Ok "auto_review"
  | other ->
      Error
        (Printf.sprintf
           "Unknown permission reviewer `%s`. Expected `user` or `auto_review`."
           other)

let approval_policy_names = [ "untrusted"; "on-request"; "never" ]

(* Permission shortcut cycle: read-only -> auto -> full. *)
let permission_mode_cycle = [ "read-only"; "auto"; "full-access" ]

let next_permission_mode current =
  let rec go = function
    | [] -> None
    | [ last ] ->
        if last = current then Some (List.hd permission_mode_cycle)
        else None
    | a :: (b :: _ as rest) ->
        if a = current then Some b else go rest
  in
  go permission_mode_cycle

let no_other_permission_modes =
  "No other permission modes are available."

(* ---- plan_implementation.rs ---- *)
let plan_implementation_title = "Implement this plan?"
let plan_implementation_yes = "Yes, implement this plan"

let plan_implementation_clear_context =
  "Yes, clear context and implement"

let plan_implementation_no = "No, stay in Plan mode"
let plan_implementation_coding_message = "Implement the plan."
let plan_default_unavailable = "Default mode unavailable"
let plan_no_approved_plan = "No approved plan available"

(* ---- protocol_requests.rs ---- *)
let invalid_permission_request e =
  "invalid permission request: " ^ e

let invalid_thread_id_user_input =
  "Invalid thread ID in user input request"

(* ---- provider_error.rs / read_only.rs ---- *)
let provider_read_only_message ~provider ~current =
  Printf.sprintf
    "This chat uses %s, but Codex now uses %s, so this chat is read-only."
    provider current

type read_only_thread =
  | External_writer
  | Archived_thread
  | Unarchived_thread

let read_only_hint = function
  | External_writer ->
      "Close it there and press R to continue here."
  | Archived_thread ->
      "Press U to unarchive this thread and continue here."
  | Unarchived_thread ->
      "Check the conversation’s status before trying to resume it again."

(* ---- realtime/failure_metrics.rs ---- *)
type realtime_failure_cause =
  | Cause_app_server_disconnect
  | Cause_app_server_request
  | Cause_audio_controls
  | Cause_audio_devices
  | Cause_audio_session
  | Cause_backend
  | Cause_connection_unknown
  | Cause_helper_startup
  | Cause_negotiation_timed_out
  | Cause_local_request
  | Cause_runtime_initialization
  | Cause_shutdown

let realtime_failure_cause_name = function
  | Cause_app_server_disconnect -> "app_server_disconnect"
  | Cause_app_server_request -> "app_server_request"
  | Cause_audio_controls -> "audio_controls"
  | Cause_audio_devices -> "audio_devices"
  | Cause_audio_session -> "audio_session"
  | Cause_backend -> "backend"
  | Cause_connection_unknown -> "connection_unknown"
  | Cause_helper_startup -> "helper_startup"
  | Cause_negotiation_timed_out -> "negotiation_timed_out"
  | Cause_local_request -> "local_request"
  | Cause_runtime_initialization -> "runtime_initialization"
  | Cause_shutdown -> "shutdown"

(* ---- realtime/session_lock.rs ---- *)
type session_lock_state =
  | Lock_initializing
  | Lock_ready
  | Lock_stopped of string
  | Lock_taken_over

let voice_stopped_lock_message =
  "Voice stopped because your session locked."

let voice_stopped_monitoring_message =
  "Voice stopped because call monitoring failed."

(* ---- realtime/transcript_replay.rs / realtime_navigation.rs ---- *)
type realtime_transcript_record = {
  record_turn_id : string;
  record_text : string;
}

let transcripts_before_turn records turn_id =
  List.filter (fun r -> r.record_turn_id <> turn_id) records

(* ---- recap.rs ---- *)
let recap_requested ~has_history = has_history

(* ---- reset_credits.rs ---- *)
type reset_credit_option = {
  credit_id : string option;
  credit_name : string;
  credit_detail : string option;
  credit_description : string;
}

let reset_credit_expiry = function
  | Some (amount, date) ->
      Printf.sprintf "Expires %s on %s" amount date
  | None -> "Does not expire"

let reset_credit_full_name = "Full reset"

let reset_credit_full_description =
  "Reset your current usage limits"

(* ---- review.rs / review_popups.rs ---- *)
type review_state = {
  is_review_mode : bool;
  recent_denials : string list;
}

let review_presets =
  [
    "Review against a base branch (PR Style)";
    "Review uncommitted changes";
    "Review a commit";
    "Custom review instructions";
  ]

let review_preset_title = "Select a review preset"
let review_base_branch_title = "Select a base branch"
let detached_head_label = "(detached HEAD)"

(* ---- safety_recourse.rs / safety_recourse/metadata.rs ---- *)
let safety_recourse_view_id = "safety-recourse"
let switch_model_title = "Turn on Daybreak for this chat?"

let safety_recourse_preparing =
  "I can’t help with this request. Preparing alternative suggestions…"

type recourse_domain = Domain_bio | Domain_cyber

let recourse_domain_name = function
  | Domain_bio -> "bio"
  | Domain_cyber -> "cyber"

type recourse_suggestion = { label : string; prompt_text : string }

type recourse = {
  explanation : string;
  suggestions : recourse_suggestion list;
}

(* ---- security_setup.rs / service_tiers.rs ---- *)
let speed_cloud_note =
  "Open the Cloud conversation before choosing a speed."

(* ---- session_header.rs ---- *)
type session_header = { header_model : string }

(* ---- session_model_selection.rs ---- *)
type picker_scope = Scope_default | Scope_session | Scope_plan_prompt

let picker_scope_label = function
  | Scope_default -> "default"
  | Scope_session -> "session"
  | Scope_plan_prompt -> "plan"

(* ---- settings_popups.rs ---- *)
let experimental_unavailable =
  "Experimental features are unavailable until startup completes."

(* ---- side.rs ---- *)
type side_conversation = {
  side_active : bool;
  context_label : string option;
}

(* ---- slash_command_args.rs ---- *)
type named_argument_value =
  | Arg_value of string
  | Arg_switch
  | Arg_boolean of bool

type named_argument = {
  arg_name : string;
  arg_value : named_argument_value;
}

type parsed_command_args = {
  positionals : string list;
  named : named_argument list;
}

(* Parse --name=value, --name value, --switch, --no-bool. *)
let parse_command_args ~value_settings ~switches words =
  let rec go positionals named = function
    | [] -> Ok { positionals = List.rev positionals;
                 named = List.rev named }
    | word :: rest ->
        if word = "--" then
          Ok
            {
              positionals = List.rev positionals @ rest;
              named = List.rev named;
            }
        else if String.length word > 2
                && String.sub word 0 2 = "--"
        then
          let body = String.sub word 2 (String.length word - 2) in
          match String.index_opt body '=' with
          | Some eq ->
              let name = String.sub body 0 eq in
              let value =
                String.sub body (eq + 1)
                  (String.length body - eq - 1)
              in
              if List.exists (fun n -> n.arg_name = name) named then
                Error
                  (Printf.sprintf
                     "Command setting `%s` was provided more than once."
                     name)
              else
                go positionals
                  ({ arg_name = name; arg_value = Arg_value value }
                   :: named)
                  rest
          | None ->
              if List.mem body switches then
                go positionals
                  ({ arg_name = body; arg_value = Arg_switch }
                   :: named)
                  rest
              else if List.mem body value_settings then
                match rest with
                | value :: rest' ->
                    go positionals
                      ({
                         arg_name = body;
                         arg_value = Arg_value value;
                       }
                       :: named)
                      rest'
                | [] ->
                    Error
                      (Printf.sprintf
                         "Command setting `%s` requires a value." body)
              else if
                String.length body > 3
                && String.sub body 0 3 = "no-"
              then
                let name =
                  String.sub body 3 (String.length body - 3)
                in
                if
                  List.exists
                    (fun n ->
                      n.arg_name = name
                      && n.arg_value = Arg_boolean true)
                    named
                then
                  Error
                    (Printf.sprintf
                       "Specify only one of --%s or --no-%s." name name)
                else
                  go positionals
                    ({
                       arg_name = name;
                       arg_value = Arg_boolean false;
                     }
                     :: named)
                    rest
              else
                go positionals
                  ({
                     arg_name = body;
                     arg_value = Arg_boolean true;
                   }
                   :: named)
                  rest
        else go (word :: positionals) named rest
  in
  go [] [] words

let invalid_command_args =
  "Invalid command arguments. Check the quoting."

(* ---- startup_submission.rs ---- *)
type submission_target =
  | Target_startup
  | Target_connecting
  | Target_cloud of string
  | Target_cloud_task of string

let startup_submission_label = function
  | Target_startup -> "Waiting for startup"
  | Target_connecting -> "Connecting"
  | Target_cloud _ | Target_cloud_task _ -> "Queued for Cloud"

(* ---- status_state.rs ---- *)
type status_indicator = {
  header : string;
  details : string option;
  details_max_lines : int;
}

type terminal_title_status =
  | Title_working
  | Title_waiting_background
  | Title_thinking

let terminal_title_status_label = function
  | Title_working -> "Working"
  | Title_waiting_background -> "Waiting for background terminal"
  | Title_thinking -> "Thinking"

type guardian_review_entry = { entry_id : string; detail : string }

let guardian_review_status entries =
  match entries with
  | [] -> None
  | [ one ] -> Some ("Reviewing approval request: " ^ one.detail)
  | many ->
      Some
        (Printf.sprintf "Reviewing %d approval requests"
           (List.length many))

let guardian_review_details entries =
  List.map (fun e -> "• " ^ e.detail) entries

(* ---- status_surface_commands.rs ---- *)
type status_surface_overrides = {
  terminal_title_items : string list option;
  status_line_items : string list option;
  status_line_use_colors : bool option;
}

(* --clear cannot combine with items (verbatim errors). *)
let parse_surface_items ~command args =
  let clear = List.mem "--clear" args in
  let items = List.filter (fun a -> a <> "--clear") args in
  if clear && items <> [] then
    Error
      (Printf.sprintf "Cannot combine --clear with %s items."
         command)
  else if clear then Ok None
  else Ok (Some items)

let parse_terminal_title_command args =
  parse_surface_items ~command:"terminal-title" args

let parse_status_line_command args =
  parse_surface_items ~command:"status-line" args

(* ---- status_view/navigation.rs ---- *)
type status_viewport = {
  selected_field : string option;
  view_offset : int;
  view_height : int;
}

let status_viewport_move vp ~delta ~total =
  {
    vp with
    view_offset =
      max 0
        (min (vp.view_offset + delta)
           (max 0 (total - vp.view_height)));
  }

(* ---- statusline_reader/resource.rs ---- *)
type read_issue =
  | Issue_timed_out
  | Issue_transport
  | Issue_rejected of int
  | Issue_response
  | Issue_envelope
  | Issue_uri
  | Issue_mime
  | Issue_tree

let read_issue_message = function
  | Issue_timed_out -> "timed out after 5 seconds"
  | Issue_transport -> "failed in transport"
  | Issue_rejected code ->
      Printf.sprintf "was rejected with code %d" code
  | Issue_response -> "returned an invalid app-server response"
  | Issue_envelope -> "expected exactly one text resource"
  | Issue_uri -> "resource URI differs from the advertised URI"
  | Issue_mime -> "resource has an unsupported MIME type"
  | Issue_tree -> "resource tree is malformed"

(* ---- statusline_state/{account,usage}.rs ---- *)
type statusline_account = {
  rate_limit_ids : string list;
  workspace_headline : string option;
}

type statusline_usage = {
  context_window_size : int option;
  used_tokens : int option;
  used_percentage : int option;
  total_cost_usd : float option;
  total_credits : float option;
}

let statusline_used_percentage u =
  match (u.used_percentage, u.used_tokens, u.context_window_size) with
  | Some pct, _, _ -> Some pct
  | None, Some used, Some size when size > 0 ->
      Some (used * 100 / size)
  | _ -> None

(* ---- transcript.rs ---- *)
type active_cell_cache_key = {
  cell_identity : int;
  revision : int;
  cache_width : int;
  render_mode : string;
  syntax_theme_revision : int;
}

type transcript_state = {
  active_cell_revision : int;
  pending_command_rows : string list;
  missing_command_result : bool;
}

let transcript_bump_revision s =
  { s with active_cell_revision = s.active_cell_revision + 1 }

(* ---- transcript_export.rs ---- *)
let loaded_only_warning =
  "Save loaded messages only. Older pages may be missing."

let transcript_export_options =
  [
    "Save the complete conversation as Markdown";
    "Copy the complete Markdown transcript";
    "Copy the loaded Markdown transcript";
  ]

(* ---- tui_mode_picker.rs ---- *)
type tui_mode = Mode_scrollback | Mode_fullscreen

let tui_mode_label = function
  | Mode_scrollback -> "Scrollback"
  | Mode_fullscreen -> "Fullscreen"

let tui_mode_description = function
  | Mode_scrollback ->
      "Native terminal copy, paste and scrollback"
  | Mode_fullscreen -> "Scroll within Codex's fullscreen view"

let tui_mode_title = "TUI mode for next launch"

let tui_mode_note =
  "Restart to apply. Launch overrides still apply."

(* ---- turn_lifecycle.rs ---- *)
type steer_hint = Steer_hidden | Steer_pending | Steer_acknowledged

type turn_lifecycle = {
  agent_turn_running : bool;
  persistent_turn : bool;
  running_from_history : bool;
  elapsed_at_idle_seconds : int option;
}

let turn_is_running t = t.agent_turn_running

(* Sleep inhibitor held while a turn runs. *)
let sleep_inhibitor_held t = t.agent_turn_running

(* ---- usage_history.rs ---- *)
type usage_history_entry = { at_ms : int; tokens : int }

let usage_history_total entries =
  List.fold_left (fun acc e -> acc + e.tokens) 0 entries

(* ---- warnings.rs ---- *)
let fallback_model_metadata_prefix = "Model metadata for `"

let fallback_model_metadata_suffix =
  "` not found. Defaulting to fallback metadata"

let fallback_model_metadata_warning slug =
  fallback_model_metadata_prefix ^ slug
  ^ fallback_model_metadata_suffix

type warning_display_state = {
  warning_count : int;
  startup_complete : bool;
  dismissed_ids : string list;
}

let warning_display_visible s = s.warning_count > 0

(* ---- working_directory.rs ---- *)
let cd_requires_idle =
  "Changing directories requires an idle primary session without queued input."

let cd_session_not_started =
  "The session must start before you can change its working directory."

let working_directory_change_allowed ~idle ~queued_input
    ~session_started =
  if not session_started then Error cd_session_not_started
  else if (not idle) || queued_input then Error cd_requires_idle
  else Ok ()
