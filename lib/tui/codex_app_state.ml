(* App small-state depth (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/app/{account_status,activity_
   groups,agent_center/{dot_rows,hints,input,mod},agent_
   message_consolidation,agent_status_feed,agents_overview_
   {archive,errors,loading,preload,selection,usage},app_
   server_thread_ownership,archived_thread,backend_banner_
   fallback,backend_preferences,clipboard,cloud_
   environments,composer_hints,config_toggles,connector_
   mentions,daemon_menu,daybreak,dots/{account,directory,
   links,panel,reactions},dynamic_tool_tasks,empty_state_
   policy,experimental_features,feedback_upload,file_change_
   approvals,footer_selection,history_completion,history_
   page_view,input/{legacy,select_mode},misalignment_policy,
   model_welcome/target,native_history,pane_motion,permission_
   shortcuts,pets,plugin_mentions,provider/{editor/form,
   fields,rpc},quick_dials,rate_limit_refresh,realtime_
   settings,reasoning_replay,recap_history,reconnect/
   {background,replacement},replay_filter,safety_recourse,
   server_version_notice,session_picker,sidebar_agent_status,
   sidebar_document/{desktop_request,diff,footer,image_
   actions,open_error},sidebar_input,sidebar_model_documents,
   sidebar_visibility,startup/wait,startup_bootstrap,startup_
   warnings,status_line_settings,task_agents,terminal_input,
   thread_event_buffer,thread_links,thread_open,thread_
   rename,tui_mode_picker,user_verification,user_
   verification_errors,user_verification_requests,workspace_
   hud}.rs at 52baeae.
   ococ reuse: lib/mini_service.ml session loop shape;
   app semantics/wording below are codex. *)

(* ---- account_status.rs ---- *)
let account_status_request_id id = "account-status-" ^ id

let account_identity_read_error =
  "failed to read account identity after account update"

(* ---- activity_groups.rs ---- *)
(* Joining older group: boundary index shifts by older size. *)
let join_activity_boundary ~boundary ~older_size =
  boundary + older_size

(* ---- agent_center/{mod,dot_rows,hints,input}.rs ---- *)
type agents_group =
  | Group_needs_you
  | Group_working
  | Group_ready
  | Group_inactive

let task_filters =
  [
    ("All", None);
    ("Needs you", Some Group_needs_you);
    ("Working", Some Group_working);
    ("Ready", Some Group_ready);
    ("Inactive", Some Group_inactive);
  ]

type dot_row = {
  row_id : string;
  row_name : string;
  primary : bool;
  shared : bool;
  row_status : string;
  created_at : int option;
  updated_at : int option;
}

let agent_center_hints =
  [
    ("Navigate", "Up/Down");
    ("Open", "Enter");
    ("Page up", "PgUp");
    ("Page down", "PgDn");
    ("First item", "Home");
    ("Last item", "End");
    ("Next group", "Tab");
    ("Previous group", "Shift-Tab");
    ("Quit", "q");
    ("New", "n");
  ]

(* ---- agent_message_consolidation.rs ---- *)
let consolidation_range ~start ~stop =
  if stop <= start then None else Some (start, stop)

(* ---- agent_status_feed.rs ---- *)
let agent_status_preview_lines = 3
let agent_status_preview_items = 6
let agent_status_preview_graphemes = 240
let agent_status_preview_indent = 4

type agent_status_preview = {
  agent_path : string;
  activity : string list;
}

let agent_status_feed_lines entries =
  "• Sub-agents running"
  :: (if entries = [] then [ "     No recent activity yet." ]
      else
        List.concat_map
          (fun e ->
            ("  • `" ^ e.agent_path ^ "`")
            :: List.map (fun a -> "    " ^ a)
                 (List.filteri
                    (fun i _ -> i < agent_status_preview_lines)
                    e.activity))
          (List.filteri
             (fun i _ -> i < agent_status_preview_items)
             entries))
  @ [ "  /subagents" ]

let agent_activity_label = function
  | `Command cmd -> "$ " ^ cmd
  | `Files_updated n -> Printf.sprintf "Updated %d file(s)" n
  | `Mcp (server, tool) -> Printf.sprintf "MCP %s/%s" server tool
  | `Tool tool -> "Tool " ^ tool
  | `Spawned -> "Spawned an agent"
  | `Sent_input -> "Sent input to an agent"

(* ---- agents_overview_{archive,errors,loading,preload,
        selection,usage}.rs ---- *)
let agents_overview_error_title = "Unable to complete action"
let return_to_command_center = "Return to command center"
let loading_task_line = "Loading task…"
let cloud_preview_timed_out = "Cloud preview timed out"
let cloud_preview_unavailable = "Cloud preview unavailable"
let agents_usage_refresh_seconds = 60
let dashboard_usage_timed_out = "dashboard usage request timed out"

type docked_selection = {
  docked_thread_id : string;
  close_dock_id : string option;
}

let agents_usage_lines ~tokens ~estimate =
  (match tokens with
   | Some t -> [ "Tokens: " ^ t ]
   | None -> [])
  @ match estimate with
    | Some e -> [ "Est. usage: " ^ e ]
    | None -> []

(* ---- app_server_thread_ownership.rs ---- *)
let owns_thread_for_routing ~owned thread_id =
  List.mem thread_id owned

(* Subagent threads route to their parent. *)
let routing_thread_id ~parent_of thread_id =
  Option.value (parent_of thread_id) ~default:thread_id

(* ---- archived_thread.rs ---- *)
let reopen_agent_error e = "Failed to reopen agent: " ^ e

(* ---- backend_banner_fallback.rs ---- *)
let switched_due_to_limits model =
  Printf.sprintf "Automatically switched to %s due to usage limits."
    model

let switched_back model =
  Printf.sprintf
    "Automatically switched back to %s because ordinary usage is available again."
    model

(* ---- backend_preferences.rs ---- *)
let backend_preference_scope = function
  | `Chatgpt id -> "chatgpt:" ^ id
  | `Local -> "local"

(* ---- clipboard.rs (app level) ---- *)
let clipboard_busy = "Clipboard busy; try again"
let last_message_label = "last message"

(* ---- cloud_environments.rs ---- *)
let cloud_environment_loading_view_id = "cloud_environment_loading"
let cloud_environment_title = "Cloud environment"
let loading_saved_environments = "Loading saved environments…"

let cloud_environment_default_detail =
  "Use the default environment with the current GitHub project, if available"

(* ---- composer_hints.rs ---- *)
let composer_hint_visible ~composer_empty ~popup_open =
  composer_empty && not popup_open

(* ---- config_toggles.rs ---- *)
type toggle_setting = Toggle_plugin of string | Toggle_hook of string

type pending_toggle = {
  setting : toggle_setting;
  in_flight : bool;
  queued : bool option;
}

(* A second toggle while in flight queues the latest value. *)
let toggle_request pending desired =
  if pending.in_flight then { pending with queued = Some desired }
  else { pending with in_flight = true }

let toggle_config_key = function
  | Toggle_plugin id -> "plugins." ^ id ^ ".enabled"
  | Toggle_hook _ -> "hooks.state"

(* ---- connector_mentions.rs ---- *)
let app_read_batch_size = 100

let connector_batches ids =
  let rec go acc = function
    | [] -> List.rev acc
    | rest ->
        let batch, remaining =
          let rec take n = function
            | [] -> ([], [])
            | x :: xs ->
                if n <= 0 then ([], x :: xs)
                else
                  let a, b = take (n - 1) xs in
                  (x :: a, b)
          in
          take app_read_batch_size rest
        in
        go (batch :: acc) remaining
  in
  go [] ids

(* ---- daemon_menu.rs ---- *)
let daemon_menu_title = "Daemon"
let daemon_not_connected =
  "Not connected to the local background server."

let daemon_running_line version =
  "Running daemon: " ^ Option.value version ~default:"unknown"

let daemon_menu_choices =
  [
    "Install latest public stable";
    "Use this CLI build";
    "Restart background server";
    "Update and exit";
  ]

(* ---- daybreak.rs (app) ---- *)
let daybreak_on_message =
  "Daybreak is on for this chat. Try your request again."

let daybreak_unconfirmed =
  "Daybreak availability could not be confirmed for this account."

(* ---- dots/{account,directory,links,panel,reactions}.rs ---- *)
let dot_unavailable = "This Dot is unavailable."

let dot_connection_closed =
  "Your Dot connection closed. Use /dot to reconnect with the current account."

type dot_discovery = Dot_idle | Dot_loading | Dot_loaded | Dot_failed

type dot_status =
  | Dot_working
  | Dot_needs_you
  | Dot_failed_status
  | Dot_disabled
  | Dot_paused
  | Dot_available
  | Dot_unknown

let dot_status_label = function
  | Dot_working -> "Working"
  | Dot_needs_you -> "Needs you"
  | Dot_failed_status -> "Failed"
  | Dot_disabled -> "Disabled"
  | Dot_paused -> "Paused"
  | Dot_available -> "Available"
  | Dot_unknown -> "Unknown"

let dot_links_refresh_seconds = 30

type dot_reaction_write =
  | Reaction_pending
  | Reaction_unconfirmed of string
  | Reaction_failed

let dot_message_unavailable = "That message is no longer available."

(* ---- dynamic_tool_tasks.rs ---- *)
type deferred_tool = {
  tool_turn_id : string;
  tool_call_id : string;
  deferred : bool;
}

(* Stale tools for a replaced backend are cancelled. *)
let cancel_stale_tools ~owner tasks =
  List.filter (fun (task_owner, _) -> task_owner <> owner) tasks

(* ---- empty_state_policy.rs (app) ---- *)
let app_empty_state_visible ~thread_count ~loading =
  thread_count = 0 && not loading

(* ---- experimental_features.rs (app) ---- *)
let experimental_save_in_progress =
  "An experimental feature save is still in progress. Retry after it finishes."

let experimental_save_error ~label e =
  Printf.sprintf "Failed to save %s setting: %s" label e

(* ---- feedback_upload.rs ---- *)
let max_client_log_size = 1024 * 1024
let feedback_dir = "feedback"
let feedback_no_home =
  "App server did not report $CODEX_HOME; cannot stage feedback logs"

(* ---- file_change_approvals.rs ---- *)
type file_change_request = {
  fc_thread_id : string;
  fc_turn_id : string;
  fc_files : string list;
}

(* ---- footer_selection.rs ---- *)
type footer_selection = { footer_index : int }

(* ---- history_completion.rs ---- *)
let history_completion_prefix entries prefix =
  List.filter
    (fun e ->
      String.length e >= String.length prefix
      && String.sub e 0 (String.length prefix) = prefix)
    entries

(* ---- history_page_view.rs ---- *)
let no_previous_message = "No previous message to edit."

(* Prepending an older page returns inserted range. *)
let prepend_page_range ~page_size ~existing =
  (0, page_size, page_size + existing)

(* ---- input/{legacy,select_mode}.rs ---- *)
let task_still_running_title = "Task is still running"
let task_exit_prompt = "Choose what happens to the current task."
let task_exit_choices = [ "Cancel task"; "Stop task"; "Keep running" ]

let select_mode_actions =
  [
    "toggle_voice"; "find_transcript"; "find"; "scroll_up";
    "scroll_down"; "page_up"; "page_down"; "half_page_up";
    "half_page_down"; "jump_top"; "jump_bottom"; "mark_markdown";
    "close"; "close_transcript";
  ]

(* ---- misalignment_policy.rs (app) ---- *)
let misalignment_continue_failed =
  "Couldn’t continue this chat. Review its latest status before trying again."

let misalignment_sections =
  [ "What we detected"; "Continuation request (quoted)" ]

(* ---- model_welcome/target.rs ---- *)
let astra_model = "gpt-6.3-astra"
let model_welcome_end = 1_800_000_000

let smaller_models =
  [
    "gpt-6-luna"; "gpt-6.1-terra"; "gpt-5.6-terra"; "gpt-5.6-luna";
  ]

(* model_welcome/target.rs version(): strip the gpt-
   prefix, take the first hyphen segment, parse each
   dot-separated component as u32 (Rust u32::from_str:
   optional leading +, digits only, no 0x/underscores,
   overflow is an error), then pop trailing zeros.  Any
   failure is None. *)
let parse_u32_rust text =
  let digits =
    if String.length text > 0 && text.[0] = '+' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if
    digits = ""
    || not
         (String.for_all
            (fun c -> c >= '0' && c <= '9')
            digits)
  then None
  else
    match int_of_string_opt digits with
    | Some n when n <= 4294967295 -> Some n
    | _ -> None

let model_version_parts model =
  if
    String.length model < 4
    || String.sub model 0 4 <> "gpt-"
  then None
  else
    let rest =
      String.sub model 4 (String.length model - 4)
    in
    let segment =
      match String.index_opt rest '-' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    let parsed =
      List.map parse_u32_rust
        (String.split_on_char '.' segment)
    in
    if List.exists (fun part -> part = None) parsed then
      None
    else
      let parts = List.filter_map Fun.id parsed in
      let rec pop_trailing_zeros = function
        | [] -> []
        | [ 0 ] -> []
        | x :: rest -> (
            match pop_trailing_zeros rest with
            | [] when x = 0 -> []
            | trimmed -> x :: trimmed)
      in
      Some (pop_trailing_zeros parts)

(* ---- native_history.rs ---- *)
let native_cells_per_frame = 32

type native_history = {
  pending_cells : string list;
  streamed_width : int option;
}

let native_history_flush_batch h =
  let batch, rest =
    let rec take n = function
      | [] -> ([], [])
      | x :: xs ->
          if n <= 0 then ([], x :: xs)
          else
            let a, b = take (n - 1) xs in
            (x :: a, b)
    in
    take native_cells_per_frame h.pending_cells
  in
  ({ h with pending_cells = rest }, batch)

(* ---- pane_motion.rs ---- *)
let pane_slide_duration_ms = 180

type pane_motion = { fraction : float; target : float }

(* Linear slide toward target over SLIDE_DURATION. *)
let pane_motion_step m ~elapsed_ms =
  let step =
    float_of_int elapsed_ms /. float_of_int pane_slide_duration_ms
  in
  let fraction =
    if m.fraction < m.target then min m.target (m.fraction +. step)
    else max m.target (m.fraction -. step)
  in
  { m with fraction }

let pane_motion_done m = m.fraction = m.target

(* ---- permission_shortcuts.rs (app) ---- *)
let permission_shortcut_cycle =
  Codex_chatwidget_state.permission_mode_cycle

(* ---- pets.rs ---- *)
let pet_render_error_note =
  "failed to render ambient pet image; disabling pet for session"

(* ---- plugin_mentions.rs ---- *)
(* plugin_is_eligible_for_mentions: installed and enabled
   and not disabled by admin. *)
let plugin_eligible_for_mentions ~installed ~enabled
    ~availability =
  installed && enabled && availability <> "DisabledByAdmin"

(* plugin_mention_description: trimmed non-empty interface
   short description, else the trimmed non-empty
   marketplace name, else None. *)
let plugin_mention_description ~short_description
    ~marketplace_name =
  let nonempty_trimmed = function
    | Some raw ->
        (* plugin_mentions.rs: Rust str::trim (Unicode
           White_Space), not OCaml String.trim. *)
        let trimmed =
          Codex_markdown_table_render.trim_whitespace raw
        in
        if trimmed <> "" then Some trimmed else None
    | None -> None
  in
  match nonempty_trimmed short_description with
  | Some _ as found -> found
  | None -> nonempty_trimmed (Some marketplace_name)

(* ---- provider/{fields,editor/form,rpc}.rs ---- *)
type provider_field =
  | Field_name
  | Field_url
  | Field_managed_url
  | Field_variable
  | Field_external_auth
  | Field_profile
  | Field_region
  | Field_project
  | Field_location
  | Field_credentials

let provider_field_label = function
  | Field_name -> "Name"
  | Field_url | Field_managed_url -> "Base URL"
  | Field_variable -> "API key variable"
  | Field_external_auth -> "External authentication"
  | Field_profile -> "AWS profile"
  | Field_region -> "AWS region"
  | Field_project -> "Project ID"
  | Field_location -> "Location"
  | Field_credentials -> "Credential file (server)"

let provider_form_errors =
  [
    "This provider configuration is read-only.";
    "Enter a provider name.";
    "Enter a base URL.";
    "Enter a base URL to use this API key variable.";
    "Enter an environment variable name.";
  ]

let provider_unconfirmed_create =
  "Could not confirm the save. Check the provider list before adding it again."

let provider_override_reason =
  "A higher-priority setting overrides this choice."

(* ---- quick_dials.rs ---- *)
let preset_outside_user_config slot =
  Printf.sprintf
    "Preset %d is defined outside your user config. Edit its source configuration instead."
    slot

let preset_saved slot = Printf.sprintf "Saved preset %d" slot

(* ---- rate_limit_refresh.rs ---- *)
type rate_limit_refresh = {
  next_id : int;
  applied_id : int;
  last_requested_ms : int option;
}

type refresh_outcome = Refresh_apply | Refresh_ignore
  | Refresh_recovery

(* Only the latest request applies; older responses ignored. *)
let refresh_finish state request_id =
  if request_id = state.next_id then Refresh_apply
  else if request_id < state.applied_id then Refresh_ignore
  else Refresh_recovery

(* ---- realtime_settings.rs ---- *)
let voice_settings_timeout_seconds = 15

type audio_device_kind = Device_microphone | Device_speaker

let audio_device_key = function
  | Device_microphone -> "microphone"
  | Device_speaker -> "speaker"

(* ---- reasoning_replay.rs ---- *)
type reasoning_replay = {
  replay_started : bool;
  replay_parts : string list;
}

(* ---- recap_history.rs ---- *)
let recap_history_max_turns = 8
let omitted_history_marker = "[Earlier exchanges omitted]\n\n"
let excerpt_marker = "\n[... excerpted ...]\n"

type recap_exchange = { user_text : string; assistant_text : string }

let recap_history_text exchanges =
  let total = List.length exchanges in
  let kept =
    if total <= recap_history_max_turns then exchanges
    else
      List.filteri
        (fun i _ -> i >= total - recap_history_max_turns)
        exchanges
  in
  (if total > recap_history_max_turns then omitted_history_marker
   else "")
  ^ String.concat "\n\n"
      (List.map
         (fun e ->
           "User: " ^ e.user_text ^ "\nAssistant: " ^ e.assistant_text)
         kept)

(* ---- reconnect/{background,replacement}.rs ---- *)
let reconnect_unavailable =
  "The connection for this conversation is unavailable. Open the session picker again."

let local_daemon_unavailable = "The local daemon is unavailable."
let side_chat_connection_lost =
  "Lost the connection while creating the side chat."

(* ---- replay_filter.rs ---- *)
(* Completed agent deltas are omitted from replay; only the
   final message is kept. *)
let omit_completed_deltas events =
  List.filter (fun (_, is_delta, completed) -> not (is_delta && completed)) events

(* ---- safety_recourse.rs (app) ---- *)
let recourse_blockers =
  [
    "permissions are still updating";
    "the blocked turn is no longer the latest turn";
    "the fork boundary could not be verified";
    "the fork is unavailable";
  ]

(* ---- server_version_notice.rs ---- *)
let server_version_overview_suffix = " · /daemon"

(* ---- session_picker.rs ---- *)
let no_session_backends = "No session backends are available."
let unable_to_resume_session = "Unable to resume session"

(* ---- sidebar_agent_status.rs ---- *)
type sidebar_agent_state =
  | Agent_starting
  | Agent_running
  | Agent_waiting
  | Agent_idle
  | Agent_completed
  | Agent_stopped
  | Agent_failed
  | Agent_closed
  | Agent_unavailable

let sidebar_agent_label = function
  | Agent_starting -> "Starting"
  | Agent_running -> "Running"
  | Agent_waiting -> "Waiting"
  | Agent_idle -> "Idle"
  | Agent_completed -> "Completed"
  | Agent_stopped -> "Stopped"
  | Agent_failed -> "Failed"
  | Agent_closed -> "Closed"
  | Agent_unavailable -> "Unavailable"

(* ---- sidebar_document/{desktop_request,diff,footer,
        image_actions,open_error}.rs ---- *)
type desktop_request = Desktop_idle | Desktop_pending
  | Desktop_finished

let desktop_errors =
  [
    "File changed. Reopen preview.";
    "Desktop busy. Try again.";
    "Desktop portal timed out";
    "Open timed out";
    "Could not open file";
  ]

let diff_lines_per_chunk = 128
let no_changes_detected = "No changes detected."

let diff_not_git_repo =
  "`/diff` — _not inside a git repository_"

type pager_hints = Hints_single_keys | Hints_with_chords

let image_preview_unavailable =
  "Image preview unavailable in this terminal"

let image_preview_unavailable_short = "Image preview unavailable"
let image_button_width = 21

let sidebar_open_errors =
  [
    "In the sidebar, press Enter to open live.";
    "No preview available for this file";
    "Preview unavailable on Windows";
    "Permission denied";
    "Check your read access, then reopen the link";
  ]

(* ---- sidebar_input.rs / sidebar_model_documents.rs /
        sidebar_visibility.rs ---- *)
type sidebar_action =
  | Sidebar_step_tab of int
  | Sidebar_activate_tab of string
  | Sidebar_close_tab of string
  | Sidebar_open_chooser
  | Sidebar_hide
  | Sidebar_restore

type pointer_result =
  | Pointer_consumed
  | Pointer_unhandled
  | Pointer_continue
  | Pointer_action of sidebar_action

(* ---- startup/wait.rs / startup_bootstrap.rs /
        startup_warnings.rs ---- *)
type startup_wait = { waiting : bool }

let merge_startup_warnings existing incoming =
  List.sort_uniq compare (existing @ incoming)

(* ---- status_line_settings.rs ---- *)
type status_line_provider_kind =
  | Provider_default
  | Provider_server
  | Provider_tool

let status_line_provider_name = function
  | Provider_default -> "default"
  | Provider_server -> "server"
  | Provider_tool -> "tool"

let status_line_save_error = "Failed to save status line provider"

(* ---- task_agents.rs ---- *)
type task_agents = { roots : string list }

(* ---- terminal_input.rs ---- *)
type input_target =
  | Input_handled
  | Input_exit
  | Input_workspace
  | Input_document
  | Input_shared_key
  | Input_conversation

type input_frame = {
  screen_width : int;
  screen_height : int;
  draws_history : bool;
  defer_inline_draw : bool;
}

(* ---- thread_event_buffer.rs ---- *)
let max_coalesced_delta_bytes = 4 * 1024
let max_buffered_delta_bytes = 256 * 1024

(* Coalesce deltas up to the per-message cap. *)
let coalesce_deltas deltas =
  let rec go acc current = function
    | [] -> List.rev (if current = "" then acc else current :: acc)
    | d :: rest ->
        if String.length current + String.length d
           > max_coalesced_delta_bytes
           && current <> ""
        then go (current :: acc) d rest
        else go acc (current ^ d) rest
  in
  go [] "" deltas

(* ---- thread_links.rs / thread_open.rs ---- *)
let invalid_linked_ancestry = "Invalid linked thread ancestry."

let linked_unavailable e =
  "Linked conversation is unavailable: " ^ e

let no_saved_transcript =
  "This conversation has no saved transcript."

let failed_load_history e = "Failed to load chat history: " ^ e

(* ---- thread_rename.rs ---- *)
type rename_origin = Rename_chat | Rename_overview

let rename_failed ~target e =
  Printf.sprintf "Failed to rename %s: %s" target e

let rename_unconfirmed title =
  Printf.sprintf
    "Connection lost before confirming the title “%s”." title

(* ---- tui_mode_picker.rs (app) ---- *)
let saved_tui_mode mode =
  Printf.sprintf
    "Saved TUI mode: %s. Restart Codex to apply; launch overrides still apply."
    mode

(* ---- user_verification*.rs ---- *)
let verification_remote_unavailable =
  "User verification is unavailable for remote workspaces."

let verification_errors =
  [
    "Could not complete user verification with the local Codex binary.";
    "The local Codex binary could not verify this request.";
    "No user-verification credential is available in the local Codex binary.";
  ]

type pending_verification = {
  verify_thread_id : string;
  verify_server : string;
  verify_request_id : string;
  verify_cancelled : bool;
}

let verification_is_pending pending ~thread_id ~server =
  List.exists
    (fun p ->
      p.verify_thread_id = thread_id && p.verify_server = server
      && not p.verify_cancelled)
    pending

let verification_cancel_thread pending thread_id =
  List.partition (fun p -> p.verify_thread_id = thread_id) pending

(* ---- workspace_hud.rs ---- *)
let workspace_hud_title = "Panes"

let workspace_hud_entries =
  [
    ("Move", "focus_pane_left/right");
    ("This pane", "open_agents");
    ("Command Center", "open_agents");
    ("Main composer", "focus_main_composer");
    ("Open in sidebar", "focus_sidebar_tabs");
    ("Hide sidebar", "focus_sidebar_content");
  ]
