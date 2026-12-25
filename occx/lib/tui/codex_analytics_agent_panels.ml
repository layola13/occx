(* Medium modules depth (T7 stub-clearing round, 261-450
   line upstream files). Upstream codex-rs/tui/src/ at
   52baeae: analytics/{activity_chart,chart,chat_panel,
   client,controls,normalize,report_data,sections,
   summary_panel,task_panel}, app/{agent_center/{navigation,
   render},agent_picker,agents_overview_{details,grouping,
   new,pins},app_server_event_targets,backend_{events,
   registry,sessions},cloud_{open,rows/selection,switch_
   wait,task_reads},config_panel,dots/{images,reply_history,
   sending},exit_summary,history_ui,link_hover,loaded_
   threads,managed_worktree_creation,model_welcome/{launch,
   star},platform_actions,provider,provider/{editor,write},
   remote_control,resume_config,right_click_paste,safety_
   buffering,sidebar_{close,document/path_actions,input_
   chooser,loading},statusline_picker,terminal_resume,thread_
   {attachment,settings},turn_tips,user_turn_submission,view_
   history,voice_owner}, app_command, app_server_session/
   {side_chat_history,startup_launch,user_message_submission},
   bottom_pane/{actionable_banner,async_questions/{input,mod,
   state},chat_composer/{completion_target,composer_layout,
   draft_state,edit_history,passive_hints,reconnect,slash_
   argument,sparkle},custom_prompt_view,effort_status_line,
   mentions_v2/{render,search_catalog},request_user_input/
   layout,shortcut_hud,shortcut_overlay/keyboard,status_
   surface_preview,textarea/{vim,wrapping},user_
   verification}, chatwidget/{interrupts,model_popup_state,
   permissions_menu,questions,realtime/recording_controls,
   realtime_settings,realtime_split_flap,reasoning_shortcuts,
   safety_buffering,status_view,statusline_reader,statusline_
   state,tool_lifecycle,usage_notice,windows_sandbox_prompts,
   worktree_picker}, dot/{live,upload}, empty_state_
   animation, external_agent_config_migration/{flow,model},
   external_editor, git_action_directives, ide_context/
   {prompt,windows_pipe}, image_decode/jpeg, inline_
   visualization, local_settings, managed_worktree_tools,
   markdown_copy/table, markdown_render/{local_links,math,
   math/render/structured,table_key_value}, pets/{image_
   protocol,picker,sixel}, recap/{display,history,mod,ocean/
   jelly}, resume_permissions, resume_picker/sources, session_
   logs/files, sidebar_file, sidebar_file/windows, startup_
   draft_input, style/contrast, system_sleep/linux, temporary_
   structured_request, terminal_capabilities/terminal_probe/
   windows, terminal_hyperlinks/bidi, terminal_program_
   status, thread_transcript, thread_transcript/tools,
   transcript_image, transcript_reflow, transcript_view/
   {copy_mode,footer,mutations,select_mode/{blocks,table},
   text_tabs}, tui/{alternate_screen,frame_requester,job_
   control,terminal_stderr,windows_console}, turn_end_
   questions, ui_tree, ui_tree/render/flex, ui_tree/theme,
   update_prompt, workspace_command, worktree_startup (.rs).
   ococ reuse: mini/mini_live/notty engines at wiring. *)

(* ---- analytics/activity_chart.rs ---- *)
let activity_week_count = 52
let activity_day_count = 7
let activity_cell_count = activity_week_count * activity_day_count
let chart_left_width = 4

type token_activity_view = View_daily | View_weekly
  | View_cumulative

let token_activity_view_label = function
  | View_daily -> "Daily"
  | View_weekly -> "Weekly"
  | View_cumulative -> "Cumulative"

let weekday_labels = [ "Su"; "Mo"; "Tu"; "We"; "Th"; "Fr"; "Sa" ]
let widen_terminal_note = "Widen terminal to show activity graph"

let activity_shown_columns width =
  max 0 (width - chart_left_width)

(* ---- analytics/chart.rs ---- *)
let chart_no_data = "No data reported for this range."

let chart_unit_label = function
  | `Tokens -> "tokens"
  | `Messages -> "messages"
  | `Calls -> "calls"
  | `Uses -> "uses"
  | `Credits -> "credits"

let chart_approximate_note =
  "Approximate · may be delayed up to 6 hours"

(* ---- analytics/chat_panel.rs ---- *)
let chat_panel_header =
  "Active in past 30 days · sorted by lifetime credits"

let chat_panel_columns =
  [ "Chat"; "Est. $ / credits"; "Lifetime credits" ]

let chat_panel_footer =
  "Local chats · excludes archived chats and subagent usage"

(* ---- analytics/client.rs ---- *)
let analytics_unavailable =
  "Analytics is unavailable for this connection."

let analytics_plan_error =
  "Couldn't load account plan. Press R to retry Analytics."

let analytics_account_changed =
  "Account changed. Press R to refresh Analytics."

(* ---- analytics/controls.rs ---- *)
type analytics_control =
  | Control_range
  | Control_group
  | Control_model
  | Control_task_metric
  | Control_dashboard
  | Control_plan_window
  | Control_zero_credit_groups

let usage_shortcuts_title = "Usage shortcuts"

(* ---- analytics/normalize.rs ---- *)
let normalize_errors =
  [
    "Analytics returned an invalid date.";
    "Unsupported message count grouping.";
    "Plan usage amount was not reported.";
    "Analytics returned an invalid amount.";
  ]

(* work_ prefix stripped from labels. *)
let normalize_label key =
  if String.length key > 5 && String.sub key 0 5 = "work_" then
    String.sub key 5 (String.length key - 5)
  else key

(* ---- analytics/report_data.rs ---- *)
type analytics_record = {
  record_date : string;
  record_values : (string * float) list;
}

type analytics_series = { series_key : string; series_label : string }

type analytics_data = {
  data_records : analytics_record list;
  data_units : string option;
  data_freshness : string option;
  data_series : analytics_series list;
}

(* ---- analytics/sections.rs ---- *)
type analytics_section =
  | Section_usage
  | Section_plugins
  | Section_credits
  | Section_chats
  | Section_activity
  | Section_skills
  | Section_plan
  | Section_summary

type section_state = {
  section_cursor : int;
  section_detail : int option;
  section_group : int;
  section_scroll : int;
}

(* ---- analytics/summary_panel.rs ---- *)
let profile_stats_unavailable = "Profile statistics unavailable."

let summary_metrics =
  [
    "Lifetime tokens"; "Peak tokens"; "Longest chat";
    "Current streak"; "Longest streak"; "Token activity";
    "Most used reasoning"; "Skills explored"; "Total skills used";
    "Total chats";
  ]

(* ---- analytics/task_panel.rs ---- *)
let task_metrics = [ "Weekly %"; "5-hour %"; "Balance credits" ]
let no_task_usage = "No task usage reported."

(* ---- app/agent_center/{navigation,render}.rs ---- *)
let status_columns_min_width = 57

type task_list_row =
  | Row_archived
  | Row_group of int
  | Row_starting_group
  | Row_starting
  | Row_task of int
  | Row_context of int
  | Row_gap
  | Row_show_more
  | Row_dot of int

type section_direction = Direction_next | Direction_previous

let agent_center_columns =
  [ "Directory"; "Project"; "Status"; "Model" ]

let agent_center_title = "Agent command center"
let agent_center_search_prompt = "Search › "

(* ---- app/agent_picker.rs ---- *)
let agent_picker_view_id = "agent-picker"
let agent_picker_page_size = 100
let agent_picker_max_threads = 1_000

(* ---- app/agents_overview_details.rs ---- *)
let overview_preview_chars = 512

let overview_attention_lines =
  [
    "Needs attention";
    "Open task to review.";
    "Waiting for approval.";
    "Waiting for your response.";
    "Task encountered an error.";
    "Latest activity";
  ]

(* ---- app/agents_overview_grouping.rs ---- *)
let grouping_max_workers = 4

type overview_grouping =
  | Grouping_project
  | Grouping_directory
  | Grouping_status
  | Grouping_model

let grouping_save_error e =
  "Failed to save Command Center grouping: " ^ e

(* ---- app/agents_overview_new.rs ---- *)
let overview_new_errors =
  [
    "Could not remove unclaimed worktree";
    "Could not start the session.";
    "Could not load the new session settings.";
  ]

(* ---- app/agents_overview_pins.rs ---- *)
let pins_batch = 8
let pins_recheck_seconds = 60
let pins_retry_seconds = 10

type shared_pins = Pins_unknown | Pins_disabled
  | Pins_listed of string list

type pin_target = Pin_shared | Pin_device | Pin_shared_and_device

let pin_toggle ids id =
  if List.mem id ids then List.filter (fun x -> x <> id) ids
  else ids @ [ id ]

(* ---- app/app_server_event_targets.rs ---- *)
type notification_target =
  | Target_thread of string
  | Target_invalid_thread of string
  | Target_app_scoped
  | Target_global

(* ---- app/backend_{events,registry,sessions}.rs ---- *)
let ignoring_other_backend_event =
  "ignoring server event from a different backend"

let ignoring_conflicting_ownership =
  "ignoring conflicting thread ownership"

type backend_update =
  | Backend_event of string
  | Backend_reconnected of string

type backend_sessions = {
  session_entries : string list;
  rediscover_cloud : bool;
}

let backend_label = function
  | `Cloud -> "Cloud"
  | `Local -> "Local"
  | `Connection n -> Printf.sprintf "Connection %d" n

(* ---- app/cloud_{open,rows/selection,switch_wait,task_reads}.rs ---- *)
type cloud_open_phase = Cloud_preparing | Cloud_committing
  | Cloud_canceled

let cloud_open_line title =
  Printf.sprintf "Esc back · Opening %s…" title

let cloud_connecting_line title =
  Printf.sprintf "Connecting to %s…" title

let cloud_queued_message_note =
  "Your message will send when you reconnect. Press Esc twice to cancel."

let cloud_draft_here = "Your draft is still here."
let cloud_connect_failed = "Couldn’t connect to Cloud"

type clipboard_handoff = Handoff_continue_editing
  | Handoff_settle_before_next_view

type cloud_switch_progress = Switch_connecting | Switch_failed

let reconnect_to_read_chat = "Reconnect to Cloud to read this chat."

(* ---- app/config_panel.rs ---- *)
let config_rebuild_error cwd =
  "Failed to rebuild config for cwd " ^ cwd

let reasoning_summaries_reconnect =
  "Reconnect to the app server to change reasoning summaries"

(* ---- app/dots/{images,reply_history,sending}.rs ---- *)
let dot_max_previews = 64
let dot_send_cancelled = "Dot send cancelled"

let dot_uploading_line ~index ~count =
  Printf.sprintf "Uploading image %d of %d…" index count

type reply_history_failure = Failure_transient | Failure_unavailable

let dot_reply_target_unavailable =
  "Reply target unavailable. Choose another message or press Esc to clear the reply."

(* ---- app/exit_summary.rs ---- *)
type resumable_thread = {
  resumable_id : string;
  resumable_name : string option;
}

let exit_resume_line t =
  "codex resume " ^ t.resumable_id

(* ---- app/history_ui.rs ---- *)
let desktop_thread_opened = "Opened this session in the Desktop app."

let powershell_single_quoted value =
  "'"
  ^ String.concat "''" (String.split_on_char '\'' value)
  ^ "'"

(* ---- app/link_hover.rs ---- *)
let link_hover_ellipsis text = "…" ^ text

(* ---- app/loaded_threads.rs ---- *)
type loaded_subagent = {
  subagent_id : string;
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
  blocks_direct_input : bool;
  subagent_running : bool;
}

(* ---- app/managed_worktree_creation.rs ---- *)
let worktree_requires_idle =
  "Creating a worktree requires an idle primary session without queued input."

(* ---- app/model_welcome/{launch,star}.rs ---- *)
let sol_model = "gpt-6.2-sol"
let plan_effort_key = "plan_mode_reasoning_effort"
let model_welcome_limit_bytes = 16 * 1024 * 1024
let star_width = 60
let star_height = 15
let star_drift = 4.4
let star_turn = 3.0
let star_morph = 1.9

(* ---- app/platform_actions.rs ---- *)
type windows_sandbox_host =
  | Host_local
  | Host_mixed
  | Host_remote
  | Host_unknown

let windows_sandbox_read_error =
  "Could not read Windows sandbox configuration and requirements from the app server."

(* side_return_shortcut_matches: a fresh ctrl-c/ctrl-d press
   (either case; extra modifiers tolerated because the
   guard is modifiers.contains(CONTROL)) returns from a
   side chat; releases/repeats and bare Esc do not. *)
let side_return_shortcut_matches ~code ~ctrl ~kind =
  kind = "Press" && ctrl
  && (String.lowercase_ascii code = "c"
      || String.lowercase_ascii code = "d")

(* ---- app/provider.rs + provider/{editor,write}.rs ---- *)
let provider_loading_view = "model_provider_loading"
let provider_list_view = "model_provider_list"
let provider_editor_view = "model_provider_editor"
let provider_saving_view = "model_provider_saving"
let create_custom_provider = "Create a custom provider or gateway"

let model_list_restart_hint =
  "Restart Codex to refresh /model. Use /exit, then run codex again."

type provider_save_notice =
  | Notice_saved of string
  | Notice_selected
  | Notice_unconfirmed_create

let provider_saving_note = "Saving model provider…"
let provider_change_in_progress =
  "A provider change is already saving."

(* ---- app/remote_control.rs ---- *)
let remote_operation_timeout_seconds = 30

let remote_admin_guidance =
  "Contact your administrator to update the background server for persistent remote control."

type remote_action =
  | Remote_menu
  | Remote_enable
  | Remote_disable
  | Remote_add_device

let remote_requires_local =
  "Remote control requires the local background server"

(* ---- app/resume_config.rs ---- *)
let resume_current_directory = "Current directory"

(* ---- app/right_click_paste.rs ---- *)
let paste_unavailable_inline =
  "Unavailable in inline mode; use your terminal's paste command"

let paste_unavailable_ssh =
  "Unavailable over SSH; use your terminal's paste command"

let paste_unavailable_wsl_auto =
  "Auto cannot identify this WSL terminal; use On or your terminal's paste command"

let paste_unavailable_android = "Unavailable on Android"

(* PasteEnvironment::status guard order: Off is always
   Ok false; then inline (non-owned) transcript, SSH and
   a terminal-owned paste reason refuse every other mode;
   Auto on WSL with an unknown owner refuses; On is true
   except on Android; Auto follows the platform default. *)
let right_click_paste_status ~mode ~transcript_owned ~ssh
    ~wsl ~owner ~android ~platform_default =
  if mode = "Off" then Ok false
  else if not transcript_owned then
    Error paste_unavailable_inline
  else if ssh then Error paste_unavailable_ssh
  else
    match owner with
    | `Terminal reason -> Error reason
    | `Unknown when mode = "Auto" && wsl ->
        Error paste_unavailable_wsl_auto
    | _ ->
        if mode = "On" then
          if android then Error paste_unavailable_android
          else Ok true
        else Ok platform_default

(* ---- app/safety_buffering.rs ---- *)
let safety_fork_wait =
  "Wait for permissions to update before forking."

let safety_retry_unavailable =
  "Failed to retry with a faster model: original turn is unavailable."

(* ---- app/sidebar_close.rs ---- *)
let sidebar_close_hints =
  [ "←/→ choose"; "Enter select"; "Esc cancel" ]

let sidebar_close_warnings =
  [ "stop the running turn"; "discard unsent input" ]

(* ---- app/sidebar_document/path_actions.rs ---- *)
type file_action =
  | Action_desktop
  | Action_open_entry of int
  | Action_back
  | Action_copy_path
  | Action_toggle_path

let path_action_labels =
  [
    "Path copied"; "Copy unconfirmed"; "Clipboard busy";
    "Could not copy path"; "copy path"; "hide path"; "show path";
    "Copying path…"; "Opening…";
  ]

(* ---- app/sidebar_input_chooser.rs ---- *)
type chooser_input = Chooser_consumed | Chooser_unhandled
  | Chooser_action

type chooser_open_target =
  | Open_agent of string
  | Open_retry
  | Open_document of string
  | Open_chat of string
  | Open_new_chat

(* ---- app/sidebar_loading.rs ---- *)
let switching_chats_line = "Switching chats…"

let side_chat_closing_note =
  "Side chat is still closing. Try again in a moment."

(* ---- app/statusline_picker.rs ---- *)
let statusline_picker_id = "statusline-providers"

let statusline_discovery_incomplete =
  "Status line provider discovery was incomplete"

(* ---- app/terminal_resume.rs ---- *)
let terminal_resume_max_report_bytes = 2048
let terminal_resume_framing = "\x1b]7577"

(* ---- app/thread_attachment.rs ---- *)
type attachment_selection_mode =
  | Select_live
  | Select_closed
  | Select_replay_only

type attachment_close_state =
  | Close_open
  | Close_reported
  | Close_checking
  | Close_closed

(* ---- app/thread_settings.rs ---- *)
let thread_settings_errors =
  [
    "failed to update app-server thread settings from TUI";
    "Failed to update thread settings";
    "Invalid sandbox policy in thread settings";
  ]

(* ---- app/turn_tips.rs ---- *)
let tip_working_delay_seconds = 30
let tip_completion_interval = 3
let tip_completion_limit = 2

type tip_phase =
  | Tip_working
  | Tip_waiting_for_history
  | Tip_complete
  | Tip_finished

type tip_surface = Surface_working | Surface_completion

(* Completion tip every 3rd completion, max 2 shown. *)
let should_show_completion_tip ~completions ~shown =
  completions > 0
  && completions mod tip_completion_interval = 0
  && shown < tip_completion_limit

(* ---- app/user_turn_submission.rs / view_history.rs /
        voice_owner.rs ---- *)
let user_submission_background_error =
  "User submission failed in a background thread"

type history_print =
  | Print_transcript_hint
  | Print_cell
  | Print_lines of string list

let voice_conversation_failed e = "Voice conversation failed: " ^ e

(* ---- app_command.rs ---- *)
type cloud_submission_intent =
  | Intent_known_turn
  | Intent_start_or_steer
  | Intent_start_if_idle
  | Intent_question_answer

type app_command =
  | Cmd_interrupt
  | Cmd_clean_background_terminals
  | Cmd_realtime_start
  | Cmd_realtime_stop
  | Cmd_realtime_speech of string
  | Cmd_run_user_shell of string
  | Cmd_compact
  | Cmd_reload_user_config
  | Cmd_set_thread_name of string

type user_verification_response =
  | Verification_accept
  | Verification_cancel
  | Verification_failed of string

(* ---- app_server_session/side_chat_history.rs ---- *)
let side_chat_preview_of_content parts =
  match parts with
  | [] -> None
  | first :: _ ->
      Some
        (match String.split_on_char '\n' first with
         | line :: _ -> line
         | [] -> first)

let attached_threads_unsupported =
  "attached threads is not supported yet"

(* ---- app_server_session/startup_launch.rs ---- *)
type startup_sandbox =
  | Startup_server
  | Startup_mode of string
  | Startup_profile of string
  | Startup_resolved_config

type startup_approval =
  | Approval_resolved_config
  | Approval_invocation of string option
  | Approval_projectless of string
  | Approval_config_override

(* ---- app_server_session/user_message_submission.rs ---- *)
let jsonrpc_server_overloaded = -32001

type user_message_admission =
  | Admission_started of string
  | Admission_steered of string
  | Admission_start_response of string
  | Admission_duplicate
  | Admission_queued of string

type submission_failure =
  | Failure_preflight of string
  | Failure_rejected of string
  | Failure_unconfirmed
  | Failure_unhandled of string

(* ---- bottom_pane/actionable_banner.rs ---- *)
type banner_dismissal = Dismissible | Persistent

let actionable_banner_hint dismissal =
  match dismissal with
  | Dismissible ->
      "Press a number to choose · esc to dismiss · type to continue"
  | Persistent -> "Press a number to choose"

let actionable_banner_arrow_hint =
  "↑↓ choose · enter select · esc dismiss · type to continue"

(* ---- bottom_pane/async_questions/{input,mod,state}.rs ---- *)
let other_option_label = "Other"
let tip_separator = "   "
let desired_spacers_between_sections = 2

type draft_answer =
  | Answer_empty
  | Answer_freeform of string
  | Answer_choice of string
  | Answer_unread_choice

type page_action = Page_next | Page_send | Page_queue

let async_answer_too_long =
  "Answer too long; shorten it before sending"

let async_scroll_option_note = "Scroll to read the entire option"

(* ---- bottom_pane/chat_composer/completion_target.rs ---- *)
type dollar_query_kind =
  | Dollar_completable
  | Dollar_shell_variable
  | Dollar_definite_parameter
  | Dollar_ambiguous_parameter
  | Dollar_invalid

(* $name completable; ${...} shell parameter; $1 positional. *)
let dollar_query_kind query =
  if query = "" then Dollar_invalid
  else if query.[0] = '{' then Dollar_definite_parameter
  else if query.[0] >= '0' && query.[0] <= '9' then
    Dollar_ambiguous_parameter
  else if
    String.for_all
      (fun c ->
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9') || c = '_' || c = '-')
      query
  then Dollar_completable
  else Dollar_invalid

(* ---- bottom_pane/chat_composer/composer_layout.rs ---- *)
let cols_with_margin = 3 (* LIVE_PREFIX_COLS + 1 *)

type composer_rows = {
  input_rows : int;
  above_input_rows : int;
  thumbnail_rows : int;
  footer_status_rows : int;
  footer_hint_rows : int;
}

let composer_total_rows r =
  r.input_rows + r.above_input_rows + r.thumbnail_rows
  + r.footer_status_rows + r.footer_hint_rows

(* ---- bottom_pane/chat_composer/draft_state.rs ---- *)
type command_prefix_handling = {
  literal_bang : bool;
  literal_slash : int option;
}

let no_shell_prefix = { literal_bang = true; literal_slash = None }

type mention_binding = {
  sigil : char;
  mention : string;
  mention_path : string;
}

(* ---- bottom_pane/chat_composer/edit_history.rs ---- *)
let max_undo_steps = 64
let max_undo_bytes = 8 * 1024 * 1024

type edit_direction = Edit_undo | Edit_redo

type edit_history = {
  undo_stack : string list;
  redo_stack : string list;
}

let edit_history_push h draft =
  let undo = h.undo_stack @ [ draft ] in
  let n = List.length undo in
  {
    undo_stack =
      if n <= max_undo_steps then undo
      else List.filteri (fun i _ -> i >= n - max_undo_steps) undo;
    redo_stack = [];
  }

let edit_history_undo h current =
  match List.rev h.undo_stack with
  | [] -> (h, None)
  | previous :: rest ->
      ( {
          undo_stack = List.rev rest;
          redo_stack = h.redo_stack @ [ current ];
        },
        Some previous )

let edit_history_redo h current =
  match List.rev h.redo_stack with
  | [] -> (h, None)
  | next :: rest ->
      ( {
          undo_stack = h.undo_stack @ [ current ];
          redo_stack = List.rev rest;
        },
        Some next )

(* ---- bottom_pane/chat_composer/passive_hints.rs ---- *)
type passive_hint_kind =
  | Hint_agents
  | Hint_shortcuts
  | Hint_action
  | Hint_interrupt
  | Hint_side
  | Hint_side_nav
  | Hint_agent_name
  | Hint_shell
  | Hint_vim
  | Hint_plan
  | Hint_goal
  | Hint_ide
  | Hint_context
  | Hint_warning

(* ---- bottom_pane/chat_composer/reconnect.rs ---- *)
type reconnect_state =
  | Reconnect_disconnected
  | Reconnect_unavailable_thread
  | Reconnect_draft_handoff
  | Reconnect_cloud_handoff

let shell_unavailable_cloud = "Shell commands are unavailable in Cloud"

(* ---- bottom_pane/chat_composer/slash_argument.rs ---- *)
type slash_argument_source =
  | Source_values of string list
  | Source_mcp_servers of string option
  | Source_blocked of string

type argument_load =
  | Argument_loading
  | Argument_ready of string list
  | Argument_unavailable

(* ---- bottom_pane/chat_composer/sparkle.rs ---- *)
let sparkle_frame_tick_ms = 150
let sparkle_idle_timeout_seconds = 15
let sparkle_idle_fade_seconds = 1

(* ---- bottom_pane/custom_prompt_view.rs ---- *)
type custom_prompt = { prompt_text : string; prompt_submit : bool }

(* ---- bottom_pane/effort_status_line.rs ---- *)
let effort_scroll_out_ms = 620
let effort_label_assemble_ms = 700
let effort_label_hold_ms = 360

(* ---- bottom_pane/mentions_v2/{render,search_catalog}.rs ---- *)
let mention_popup_height = 8 + 9 (* MAX_POPUP_ROWS + 9 *)
let mentions_title = "Mentions"

let mentions_subtitle =
  "Files, directories, plugins, skills and tasks"

let mentions_search_prompt = "Type to search mentions"

let mention_insert_text = function
  | `Task title -> "@" ^ title
  | `Skill name -> "$" ^ name
  | `Plugin name -> "@" ^ name
  | `File path -> "@" ^ path

(* ---- bottom_pane/request_user_input/layout.rs ---- *)
type request_layout = {
  question_rows : int;
  option_rows : int;
  footer_rows : int;
}

(* ---- bottom_pane/shortcut_hud.rs ---- *)
let hud_column_gap = 2
let hud_min_column_width = 32
let hud_command_separator = "   "
let hud_single_column_entry_limit = 5
let hud_cancel_hint = "Esc cancel"

let hud_columns ~width ~entries =
  if entries <= hud_single_column_entry_limit then 1
  else max 1 (width / (hud_min_column_width + hud_column_gap))

(* ---- bottom_pane/shortcut_overlay/keyboard.rs ---- *)
let keyboard_rows = 6
let keyboard_nav_start = 52
let keyboard_inner_width = keyboard_nav_start + 16
let keyboard_width = keyboard_inner_width + 4

type keyboard_density = Keyboard_compact | Keyboard_roomy

(* ---- bottom_pane/status_surface_preview.rs ---- *)
let status_preview_values =
  [
    ("app-name", "codex");
    ("project-name", "my-project");
    ("project-root", "~/my-project");
    ("current-dir", "~/my-project/subdir");
    ("hostname", "my-host");
    ("status", "Working");
    ("thread-name", "thread name");
    ("thread-title", "thread title");
  ]

(* ---- bottom_pane/textarea/{vim,wrapping}.rs ---- *)
type vim_mode = Vim_normal | Vim_insert | Vim_replace
type vim_operator = Op_delete | Op_yank | Op_change

type vim_pending =
  | Pending_none
  | Pending_operator of vim_operator
  | Pending_text_object
  | Pending_replace
  | Pending_find

(* ---- bottom_pane/user_verification.rs ---- *)
type verification_choice = Choice_verify | Choice_cancel

type verification_phase =
  | Phase_prompt
  | Phase_waiting
  | Phase_complete

let verification_labels =
  [ "Verify and approve"; "Cancel this request" ]

(* ---- chatwidget/interrupts.rs ---- *)
type interrupt_request =
  | Interrupt_exec_approval
  | Interrupt_patch_approval
  | Interrupt_elicitation
  | Interrupt_user_input

(* ---- chatwidget/model_popup_state.rs ---- *)
let persistent_model_view_id = "persistent-models"
let persistent_model_title = "Select a Model for Persistent Mode"

let persistent_model_saving_note =
  "Saving the default provider. Try /model after the save finishes."

(* ---- chatwidget/permissions_menu.rs ---- *)
let permission_menu_entries =
  [
    ( "read-only",
      "Read workspace files, with approval required for edits or internet access" );
    ("auto", "Edit workspace files, with approval for internet access");
    ("full-access", "Edit files and access the internet without approval");
  ]

(* ---- chatwidget/questions.rs ---- *)
type question_prune = Prune_settled | Review_unresolved
let question_requested_line = "Question requested"

(* ---- chatwidget/realtime/recording_controls.rs ---- *)
let mic_update_error e = "Failed to update microphone: " ^ e

let mute_before_voice_note =
  "Start voice mode before muting the microphone."

(* ---- chatwidget/realtime_settings.rs ---- *)
let voice_settings_title = "Voice settings"

let voice_settings_entries =
  [
    "Back"; "Set sound devices"; "Choose a voice"; "Select voice";
    "Input device"; "Output device";
  ]

let voice_settings_note =
  "Applies to your next voice conversation."

(* ---- chatwidget/realtime_split_flap.rs ---- *)
let split_flap_frame_ms = 45
let split_flap_animation_ms = 675
let split_flap_tile_settle_ms = 180

(* ---- chatwidget/reasoning_shortcuts.rs ---- *)
type reasoning_direction = Reasoning_lower | Reasoning_raise

let reasoning_at_lowest label =
  Printf.sprintf "Reasoning is already at the lowest level (%s)."
    label

let reasoning_at_highest label =
  Printf.sprintf "Reasoning is already at the highest level (%s)."
    label

(* ---- chatwidget/safety_buffering.rs ---- *)
let safety_buffering_view_id = "safety-buffering-prompt"

let safety_buffering_learn_more =
  "https://help.openai.com/en/articles/20001326"

(* ---- chatwidget/status_view.rs ---- *)
let status_heading_rows = 3
let status_report_gaps = 2

(* ---- chatwidget/statusline_reader.rs ---- *)
let statusline_input_debounce_ms = 300
let statusline_refresh_seconds = 1
let statusline_read_timeout_seconds = 5

(* ---- chatwidget/statusline_state.rs ---- *)
type statusline_phase =
  | Phase_starting
  | Phase_ready
  | Phase_working
  | Phase_waiting
  | Phase_thinking

(* ---- chatwidget/tool_lifecycle.rs ---- *)
let tool_edited_label = "Edited"

(* ---- chatwidget/usage_notice.rs ---- *)
let spend_limit_thresholds = [ 50; 75; 90; 100 ]

let usage_warning_crossed ~percent =
  List.filter (fun t -> percent >= t) spend_limit_thresholds

(* ---- chatwidget/windows_sandbox_prompts.rs ---- *)
let windows_sandbox_prompt_key =
  "codex.windows_sandbox.elevated_prompt_shown"

(* ---- chatwidget/worktree_picker.rs ---- *)
let worktree_browser_view_id = "managed-worktrees"

let worktree_picker_title = function
  | `New -> "Where should the new conversation run?"
  | `Fork -> "Where should the forked conversation run?"

let worktree_picker_choices =
  [ "Use current Git worktree"; "Create a new worktree" ]

(* ---- dot/live.rs / dot/upload.rs ---- *)
let dot_topic = "calpico-chatgpt-messaging"

type dot_live_status =
  | Live_idle
  | Live_working
  | Live_waiting
  | Live_failed

let dot_max_image_bytes = 20 * 1024 * 1024
let dot_max_images = 10

(* ---- empty_state_animation.rs ---- *)
let empty_animation_frame_ms = 50
let settled_blossom = 0.5
let stage_rows = 21
let min_stage_rows = 14

(* ---- external_agent_config_migration/{flow,model}.rs ---- *)
let migration_no_items =
  "No compatible setup was found to bring over."

type migration_flow =
  | Migration_started
  | Migration_no_items
  | Migration_cancelled
  | Migration_error of string

let migration_categories =
  [
    ("Tools & setup",
     "Settings, instructions, integrations, agents, commands, and skills");
    ("Current project", "Add Codex files alongside your existing setup");
  ]

(* ---- external_editor.rs ---- *)
type editor_error =
  | Editor_missing
  | Editor_parse_failed
  | Editor_empty_command

let editor_error_message = function
  | Editor_missing -> "neither VISUAL nor EDITOR is set"
  | Editor_parse_failed -> "failed to parse editor command"
  | Editor_empty_command -> "editor command is empty"

(* VISUAL wins over EDITOR by presence only
   (external_editor.rs resolve_editor_command: env::var
   or_else falls through only when unset).  A set-but-
   blank value does not fall through; blank by Rust
   str::trim (Unicode White_Space) parses to zero parts,
   the empty-command error. *)
let editor_command ~visual ~editor =
  let raw = match visual with Some v -> Some v | None -> editor in
  match raw with
  | None -> Error Editor_missing
  | Some v ->
      if Codex_markdown_table_render.trim_whitespace v = ""
      then Error Editor_empty_command
      else Ok v

(* ---- git_action_directives.rs ---- *)
type git_action =
  | Git_stage
  | Git_commit
  | Git_create_branch
  | Git_push
  | Git_create_pr

let code_comment_line ~priority ~title =
  Printf.sprintf "[P%d] %s" priority title

(* ---- ide_context/{prompt,windows_pipe}.rs ---- *)
let max_active_selection_chars = 40_000
let max_open_tabs = 100
let max_open_tabs_chars = 20_000

let ide_prompt_sections =
  [ "## Active file:"; "## Active selection range:";
    "## Active selection ranges:" ]

(* ---- image_decode/jpeg.rs ---- *)
let jpeg_markers = [ "Exif"; "Adobe"; "RGB" ]

(* ---- inline_visualization.rs ---- *)
let inline_vis_directive_prefix = "::codex-inline-vis{"
let inline_vis_max_fragment_bytes = 2 * 1024 * 1024

(* ---- local_settings.rs ---- *)
type local_settings = {
  animations : bool;
  default_hosts : string list;
  default_cloud_environments : string list;
}

(* ---- managed_worktree_tools.rs ---- *)
let worktree_trusted_error =
  "Worktree tools require a trusted source project"

let worktree_args_too_large = "Worktree arguments are too large"

(* ---- markdown_copy/table.rs ---- *)
let markdown_table_row cells =
  "| " ^ String.concat " | " cells ^ " |"

let escape_table_cell s =
  String.concat "\\|" (String.split_on_char '|' s)

(* ---- markdown_render/local_links.rs ---- *)
type local_link_target =
  | Link_unknown
  | Link_folder
  | Link_file of int option (* line *)

(* path:line:col and path#Lline suffixes. *)
let parse_local_link_suffix path =
  match String.rindex_opt path ':' with
  | Some i -> (
      let suffix =
        String.sub path (i + 1) (String.length path - i - 1)
      in
      match int_of_string_opt suffix with
      | Some line ->
          (String.sub path 0 i, Link_file (Some line))
      | None -> (path, Link_file None))
  | None -> (path, Link_file None)

(* ---- markdown_render/math.rs + math/render/structured.rs ---- *)
let max_math_bytes = 4096

let math_delimiters = [ "\\("; "\\["; "$$"; "\\]"; "\\)" ]

type math_position = Math_above | Math_below

let boxed_math_line width =
  String.concat "" (List.init (width + 2) (fun _ -> "─"))

(* ---- markdown_render/table_key_value.rs ---- *)
let kv_field_leading_padding = 1
let kv_field_gap = 2
let kv_min_value_width = 3
let kv_min_aligned_compact_value_width = 12

(* ---- pets/{image_protocol,picker,sixel}.rs ---- *)
let kitty_chunk_size = 4096
let sixel_cache_version = "v2"
let sixel_band_height = 6
let sixel_palette_colors = 256
let sixel_transparent_alpha_threshold = 128
let pet_picker_view_id = "pet-picker"
let pet_picker_preview_width = 30
let pet_picker_title = "Select Pet"
let pet_picker_subtitle = "Choose a pet to wake in the terminal."
let pet_picker_filter_prompt = "Type to filter pets"
let pet_disable_words =
  [ "disable"; "disabled"; "hide"; "hidden"; "off"; "none" ]

(* Kitty graphics chunking at KITTY_CHUNK_SIZE. *)
let kitty_chunks payload =
  let rec go i acc =
    if i >= String.length payload then List.rev acc
    else
      let n = min kitty_chunk_size (String.length payload - i) in
      go (i + n) (String.sub payload i n :: acc)
  in
  go 0 []

(* ---- recap/{display,history,mod,ocean/jelly}.rs ---- *)
let recap_animation_image_id = 0xC0E0
let recap_year = 2026

type recap_offer = Recap_offered | Recap_watch | Recap_dismiss
  | Recap_replay

let recap_offer_lines =
  [
    Printf.sprintf "Watch %d recap" recap_year;
    "Your year in Codex";
    "Watch now";
    Printf.sprintf "Don’t ask again for %d" recap_year;
  ]

(* ---- resume_permissions.rs ---- *)
let resume_permission_keys =
  [
    "approval_policy"; "approvals_reviewer"; "default_permissions";
    "sandbox_mode"; "sandbox_workspace_write"; "permissions";
    "network";
  ]

(* ---- resume_picker/sources.rs ---- *)
let resume_source_errors =
  [
    "No session backends are available.";
    "The session's backend is unavailable.";
    "The session backend disconnected.";
    "Picker source task stopped unexpectedly";
  ]

(* ---- session_logs/files.rs ---- *)
let log_segment_bytes = 1024 * 1024
let log_heartbeat_seconds = 3600
let log_retention_seconds = 72 * 3600
let log_feedback_bytes = 8 * 1024 * 1024

(* ---- sidebar_file.rs / sidebar_file/windows.rs ---- *)
type sidebar_file_mode = File_default | File_preview
  | File_sidebar_only

type sidebar_file_action =
  | File_open
  | File_open_default
  | File_open_browser
  | File_reveal

let sidebar_file_changed = "File changed. Reopen preview."
let sidebar_file_failed = "Could not open file"

(* ---- startup_draft_input.rs ---- *)
let startup_waiting_line = "Waiting for startup"

(* ---- style/contrast.rs ---- *)
let min_text_contrast = 4.5
let max_cached_foregrounds = 512

(* WCAG relative luminance + contrast ratio. *)
let relative_luminance (r, g, b) =
  let channel v =
    let v = float_of_int v /. 255. in
    if v <= 0.03928 then v /. 12.92
    else ((v +. 0.055) /. 1.055) ** 2.4
  in
  (0.2126 *. channel r) +. (0.7152 *. channel g)
  +. (0.0722 *. channel b)

let contrast_ratio a b =
  let la = relative_luminance a and lb = relative_luminance b in
  let lighter = max la lb and darker = min la lb in
  (lighter +. 0.05) /. (darker +. 0.05)

let is_readable ~fg ~bg =
  contrast_ratio fg bg >= min_text_contrast

(* ---- system_sleep/linux.rs ---- *)
let sleep_cleanup_timeout_seconds = 1
let sleep_initial_retry_seconds = 1
let sleep_max_retry_seconds = 30

(* Exponential retry backoff capped at MAX_RETRY. *)
let sleep_retry_delay attempt =
  min sleep_max_retry_seconds
    (sleep_initial_retry_seconds lsl min attempt 5)

(* ---- temporary_structured_request.rs ---- *)
let structured_turn_timeout_seconds = 30
let structured_response_max_bytes = 8 * 1024

type structured_request_kind = Structured_title | Structured_recap

(* ---- terminal_capabilities/terminal_probe/windows.rs ---- *)
let max_windows_probe_records = 64 * 1_024
let windows_probe_read_records = 64

(* ---- terminal_hyperlinks/bidi.rs ---- *)
(* Bidi embedding level parity: even LTR, odd RTL. *)
let bidi_is_rtl level = level mod 2 = 1

(* ---- terminal_program_status.rs ---- *)
type program_status =
  | Status_cleared
  | Status_reported of string
  | Status_invalidated

(* ---- thread_transcript.rs / thread_transcript/tools.rs ---- *)
let no_transcript_content = "No transcript content available"

let tool_transcript_status = function
  | `In_progress -> "In progress at last update"
  | `Completed -> "Completed"
  | `Failed -> "Failed"
  | `Declined -> "Declined"

(* ---- transcript_image.rs ---- *)
let first_image_id = 0xC100
let transcript_image_pixels = 160 * 80

type transcript_image_kind =
  | Image_inspected
  | Image_generated
  | Image_inline

(* ---- transcript_reflow.rs ---- *)
let transcript_reflow_debounce_ms = 75

(* Resize pushes the debounce deadline out. *)
let reflow_deadline ~now_ms =
  now_ms + transcript_reflow_debounce_ms

(* ---- transcript_view/{copy_mode,footer,mutations,
        select_mode/{blocks,table},text_tabs}.rs ---- *)
let copy_mode_options =
  [ "Whole response"; "User message"; "Code block"; "Blockquote" ]

let transcript_footer_hint =
  "↑/↓/j/k select · g/G ends · enter copy · esc close"

type select_table_mode = Select_cells | Select_text

(* Tab stops every 8 columns (text_tabs.rs). *)
let next_tab_stop col = ((col / 8) + 1) * 8

let expand_tabs line =
  let buf = Buffer.create (String.length line) in
  let col = ref 0 in
  String.iter
    (fun c ->
      if c = '\t' then (
        let spaces = next_tab_stop !col - !col in
        Buffer.add_string buf (String.make spaces ' ');
        col := !col + spaces)
      else (
        Buffer.add_char buf c;
        incr col))
    line;
  Buffer.contents buf

(* ---- tui/alternate_screen.rs ---- *)
let mouse_capture_enable =
  "\x1b[?1000h\x1b[?1002h\x1b[?1003h\x1b[?1006h"

let mouse_capture_disable =
  "\x1b[?1006l\x1b[?1003l\x1b[?1002l\x1b[?1000l"

let alternate_screen_enter = "\x1b[?1049h"
let alternate_screen_leave = "\x1b[?1049l"

(* ---- tui/frame_requester.rs ---- *)
let frame_one_year_seconds = 60 * 60 * 24 * 365

(* ---- tui/job_control.rs ---- *)
let suspend_key = "ctrl-z"

type job_resume = Resume_realign_inline | Resume_restore_alt

(* ---- tui/terminal_stderr.rs ---- *)
let stderr_suppression_active_error =
  "terminal stderr suppression is already active"

(* ---- tui/windows_console.rs ---- *)
let enable_virtual_terminal_input = 0x0200

type windows_input_state =
  | Input_inactive
  | Input_resuming
  | Input_records
  | Input_framed

(* ---- turn_end_questions.rs ---- *)
let question_marker = ":::question_for_user"

(* Extract :::question_for_user block body. *)
let extract_turn_end_question text =
  let ml = String.length question_marker in
  let rec find i =
    if i + ml > String.length text then None
    else if String.sub text i ml = question_marker then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some i ->
      let rest =
        String.sub text (i + ml) (String.length text - i - ml)
      in
      Some (String.trim rest)

(* ---- ui_tree.rs / ui_tree/render/flex.rs / ui_tree/theme.rs ---- *)
let ui_extensions_version = 1
let ui_max_safe_integer = (1 lsl 53) - 1
let ui_max_text_bytes = 16 * 1024
let badge_tint_alpha = 0.15
let invalid_hex_color = "expected #RRGGBB"

type ui_theme_color =
  | Theme_primary
  | Theme_surface
  | Theme_accent
  | Theme_black
  | Theme_red
  | Theme_green
  | Theme_yellow
  | Theme_blue
  | Theme_magenta
  | Theme_cyan
  | Theme_white

let parse_hex_color s =
  if String.length s = 7 && s.[0] = '#' then
    match int_of_string_opt ("0x" ^ String.sub s 1 6) with
    | Some n -> Ok ((n lsr 16) land 0xFF, (n lsr 8) land 0xFF, n land 0xFF)
    | None -> Error invalid_hex_color
  else Error invalid_hex_color

(* ---- update_prompt.rs ---- *)
let release_notes_url =
  "https://github.com/openai/codex/releases/latest"

type update_choice =
  | Update_now
  | Update_not_now
  | Update_dont_remind

(* ---- workspace_command.rs ---- *)
let workspace_gh_timeout_note = "timed out checking gh permissions"

(* ---- worktree_startup.rs ---- *)
let worktree_bind_error = "failed to bind managed worktree thread"

let worktree_untrusted_error =
  "`--worktree` cannot create a checkout from an explicitly untrusted source"
