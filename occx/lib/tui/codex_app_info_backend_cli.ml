(* Top-level small modules depth (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/{activation_key_guard,
   additional_dirs,app_info,app_server_approval_conversions,
   app_server_connection,assistant_directives,async_question_
   reply,attachment_files,auto_review_denials,backend_banners,
   backend_id,cli,collaboration_modes,command_output,copy_
   input_guard,daemon_recovery,daemon_startup,daemon_
   telemetry,daybreak,device_login,dynamic_tools_response,
   exec_command,experimental_features,file_search,footer_hint,
   gateway_organization_notice,goal_display,goal_files,hooks_
   rpc,ide_context,image_decode,live_call,local_chatgpt_auth,
   main,managed_new_thread_defaults,managed_worktree_tool_
   specs,motion,multi_agents_history,named_session_lookup,npm_
   registry,open_in_codex,permission_discovery,projectless,
   reactive,realtime_call,rendered_selection,screen_reader,
   screen_reader_windows,security_setup,service_tier_
   resolution,session_lock,session_logs,session_queue_
   commands,session_resume,session_start,session_state,
   shimmer,shortcut_help,sidebar_image,sidebar_tab_strip,
   skills_helpers,startup_draft_handoff,startup_draft_layout,
   startup_preflight,startup_presentation,startup_recovery,
   subscription,summary_shimmer,system_motion,system_sleep,
   terminal_size_telemetry,terminal_visualization_
   instructions,text_selection,thread_color,thread_label,
   thread_links,tool_output,transcript_mode,turn_tip,
   unarchive_prompt,update_action,update_versions,updates,
   updates_cache,user_prompt,version,vim_search,windows_
   sandbox,workspace_messages,worktree_browser}.rs at 52baeae.
   ococ reuse: lib/tui_notty.ml terminal, lib/mini.ml loop;
   semantics/wording below are codex. *)

(* ---- version.rs ---- *)
let codex_cli_version_env = "CARGO_PKG_VERSION"

(* ---- activation_key_guard.rs ---- *)
let initial_guard_ms = 1000
let legacy_repeat_guard_ms = 1000

type activation_suppression =
  | Suppress_view_transition
  | Suppress_reported_repeats
  | Suppress_press_only_fallback

type activation_key_guard = {
  guard_key : string;
  block_until_ms : int;
  legacy_repeat_fallback : bool;
  ignore_paired_release : bool;
  guard_active : bool;
}

let guard_blocks g ~key ~now_ms =
  g.guard_active && g.guard_key = key && now_ms < g.block_until_ms

(* ---- additional_dirs.rs ---- *)
(* Warning when additional dirs fall outside writable roots
   under read-only sandbox; none for workspace-write /
   danger-full-access. *)
let additional_dirs_warning ~sandbox_mode dirs =
  match sandbox_mode with
  | "workspace-write" | "danger-full-access" -> None
  | _ ->
      if dirs = [] then None
      else
        Some
          (Printf.sprintf
             "Additional directories are not writable under the current sandbox: %s"
             (String.concat ", " dirs))

(* ---- app_info.rs ---- *)
type app_info = {
  app_id : string;
  app_name : string;
  app_description : string option;
}

(* ---- app_server_approval_conversions.rs ---- *)
let approval_path_must_be_absolute = "path must be absolute"

let validate_approval_path path =
  if String.length path > 0 && path.[0] = '/' then Ok path
  else Error approval_path_must_be_absolute

(* ---- app_server_connection.rs ---- *)
let cloud_reconnect_note =
  "Reopen Codex to reconnect the cloud backend."

let embedded_no_remote =
  "embedded sessions have no remote connection"

let tui_client_name = "codex-tui"

(* ---- assistant_directives.rs ---- *)
type quote_escaping = Escape_literal | Escape_backslash

type assistant_directive = {
  directive_name : string;
  directive_label : string option;
  attributes : (string * string) list;
  raw : string;
}

let is_directive_name_byte c =
  (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '-'
  || c = '_'

(* Parse ::codex-followup{...} style directives. *)
let parse_directive text =
  let prefix = "::" in
  if String.length text <= 2 || String.sub text 0 2 <> prefix then
    None
  else
    let rest = String.sub text 2 (String.length text - 2) in
    let rec name_end i =
      if i < String.length rest && is_directive_name_byte rest.[i]
      then name_end (i + 1)
      else i
    in
    let n = name_end 0 in
    if n = 0 then None
    else
      Some
        {
          directive_name = String.sub rest 0 n;
          directive_label = None;
          attributes = [];
          raw = text;
        }

(* ---- async_question_reply.rs ---- *)
let async_reply_max_field_bytes = 512

type async_question_reply = {
  question_item_id : string;
  reply_question : string;
  reply_answer : string;
}

let truncate_field s =
  if String.length s <= async_reply_max_field_bytes then s
  else String.sub s 0 async_reply_max_field_bytes

let async_replies_text replies =
  String.concat "\n\n"
    (List.map
       (fun r ->
         Printf.sprintf "Re: %s\n%s" r.reply_question r.reply_answer)
       replies)

(* ---- attachment_files.rs ---- *)
let attachment_dir = "attachments"
let approved_plan_filename = "approved-plan.md"

let attachment_no_home_error =
  "App server did not report $CODEX_HOME; cannot create attachment"

let attachment_path ~codex_home ~filename =
  codex_home ^ "/" ^ attachment_dir ^ "/" ^ filename

(* ---- auto_review_denials.rs ---- *)
let max_recent_denials = 10

type recent_denials = { denials : string list }

let push_denial r summary =
  let denials = r.denials @ [ summary ] in
  let n = List.length denials in
  {
    denials =
      if n <= max_recent_denials then denials
      else List.filteri (fun i _ -> i >= n - max_recent_denials) denials;
  }

let denial_summary = function
  | `Terminal_input (process_id, stdin) ->
      Printf.sprintf "send input to terminal %s: %s" process_id stdin
  | `Patch files ->
      if List.length files = 1 then
        "apply_patch touching " ^ List.hd files
      else
        Printf.sprintf "apply_patch touching %d files"
          (List.length files)
  | `Network target -> "network access to " ^ target
  | `Mcp (tool, label) -> Printf.sprintf "MCP %s on %s" tool label
  | `Permission detail -> "permission request: " ^ detail

(* ---- backend_banners.rs ---- *)
let luna_reserve_banner = "luna_reserve"
let luna_reserve_recovery_view_id = "luna-reserve-recovery"

type banner_presentation = Banner_inline | Banner_dismissible

type backend_banner = {
  banner_type : string;
  banner_title : string;
  banner_description : string;
  ctas : (string * string) list;
  reset_at : int option;
  model_slug : string option;
  blocked_model_slug : string option;
}

(* ---- backend_id.rs ---- *)
let foreign_session_message =
  "This session belongs to a different backend. Open the session picker again."

type thread_key = { backend_id : string; thread_id : string }

let thread_key_equal a b =
  a.backend_id = b.backend_id && a.thread_id = b.thread_id

(* ---- cli.rs / main.rs ---- *)
type tui_cli = {
  prompt : string option;
  strict_config : bool;
  resume_picker : bool;
  resume_last : bool;
  no_alt_screen : bool;
  search : bool;
}

let cli_error_line message = "ERROR: " ^ message

(* ---- collaboration_modes.rs ---- *)
type collaboration_mode = Mode_default | Mode_plan

let next_collaboration_mode = function
  | Mode_default -> Mode_plan
  | Mode_plan -> Mode_default

(* ---- command_output.rs ---- *)
let command_poll_interval_ms = 10
let command_max_output_bytes = 4096

let truncate_command_output bytes =
  if String.length bytes <= command_max_output_bytes then bytes
  else String.sub bytes 0 command_max_output_bytes

(* ---- copy_input_guard.rs ---- *)
type copy_input_guard = { guard_armed : bool }

(* ---- daemon_recovery.rs / daemon_startup.rs /
        daemon_telemetry.rs ---- *)
let daemon_failure_hint =
  "To work without the background server, rerun the same command with --no-daemon"

let config_override_exclusion =
  "a command-line configuration override (-c, --enable, or --disable)"

let wsl_drvfs_exclusion =
  "a Windows-mounted WSL CODEX_HOME (DrvFS/9p)"

let oss_endpoint_exclusion =
  "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"

let custom_oss_provider_exclusion = "--oss with a custom provider"
let gateway_sign_in_exclusion = "custom provider or gateway sign-in"

let elevated_launch_warning =
  "Running as administrator: shared background server disabled."

let daemon_recovery_choices =
  [
    "Run without daemon this time";
    "Restart with these settings (recommended)";
    "Restart with these settings";
  ]

let daemon_incompatible_title =
  "Background server has incompatible feature settings"

let daemon_cannot_use_title = "Cannot use the background server"

type daemon_launch_outcome =
  | Daemon_started
  | Daemon_already_running
  | Daemon_restarted
  | Daemon_failed
  | Daemon_unconfirmed

let daemon_outcome_name = function
  | Daemon_started -> "started"
  | Daemon_already_running -> "already_running"
  | Daemon_restarted -> "restarted"
  | Daemon_failed -> "failed"
  | Daemon_unconfirmed -> "unconfirmed"

let daemon_telemetry_event = "codex.daemon.start"

(* ---- daybreak.rs ---- *)
type daybreak_notice =
  | Notice_apply
  | Notice_astra
  | Notice_disabled
  | Notice_enabled
  | Notice_switch_model of string

let daybreak_models =
  [ "gpt-daybreak-blue-latest"; "gpt-daybreak-red-latest" ]

let is_daybreak_model model =
  List.mem model daybreak_models
  || (String.length model > 11
      && String.sub model 0 11 = "codex-auto-")

(* ---- device_login.rs ---- *)
let gateway_sign_in_failed = "Gateway sign-in failed"

let gateway_sign_in_lost =
  "Lost the gateway sign-in result. Restart Codex to check the connection."

let needs_device_login ~supports_device_auth ~prefer_device =
  supports_device_auth && prefer_device

(* ---- dynamic_tools_response.rs ---- *)
let dynamic_response_max_bytes = 8_000

let truncate_dynamic_response s =
  if String.length s <= dynamic_response_max_bytes then s
  else String.sub s 0 dynamic_response_max_bytes ^ "… truncated"

(* ---- exec_command.rs ---- *)
(* strip_bash_lc_and_escape: unwrap bash -lc '...' and
   shell-quote arguments for display. *)
let shell_quote arg =
  let needs_quote =
    arg = ""
    || String.exists
         (fun c ->
           List.mem c
             [ ' '; '\t'; '\''; '"'; '&'; '|'; ';'; '$'; '`'; '\\' ])
         arg
  in
  if not needs_quote then arg
  else
    "'"
    ^ String.concat "'\\''" (String.split_on_char '\'' arg)
    ^ "'"

let strip_bash_lc command =
  match command with
  | shell :: "-lc" :: script :: _
    when Filename.basename shell = "bash"
         || Filename.basename shell = "zsh"
         || Filename.basename shell = "sh" ->
      script
  | _ -> String.concat " " (List.map shell_quote command)

let relativize_to_home ~home path =
  if home <> "" && path = home then "~"
  else if
    home <> "" && String.length path > String.length home
    && String.sub path 0 (String.length home) = home
    && path.[String.length home] = '/'
  then
    "~"
    ^ String.sub path (String.length home)
        (String.length path - String.length home)
  else path

(* ---- experimental_features.rs ---- *)
type feature_write_result = {
  features : string list;
  feature_warning : string option;
}

let experimental_request_failed = "Experimental feature request failed"

let experimental_page_too_large =
  "Experimental feature page exceeds requested limit"

let experimental_repeated_cursor =
  "Experimental feature pagination repeated a cursor"

(* ---- file_search.rs ---- *)
type file_search_state = {
  latest_query : string;
  session_token : int;
}

(* Stale session results are dropped by token. *)
let file_search_accepts state token = state.session_token = token

(* ---- footer_hint.rs ---- *)
type footer_hint =
  | Hint_key of string * string
  | Hint_button of string
  | Hint_status of string

let hint_line hints =
  String.concat " · "
    (List.map
       (function
         | Hint_key (keys, label) -> keys ^ " " ^ label
         | Hint_button label -> label
         | Hint_status text -> text)
       hints)

let shortcut_hint keys label = keys ^ " " ^ label

(* ---- gateway_organization_notice.rs ---- *)
type org_notice = {
  notice_body : string;
  presented : bool;
  dismissed : bool;
}

let org_notice_load_failed_reason = "organizationMessageLoadFailed"

(* ---- goal_display.rs / goal_files.rs ---- *)
let goal_usage_line =
  "Usage: /goal [<objective>|clear|edit|pause|resume]"

type goal_display_status =
  | Goal_display_active
  | Goal_display_paused
  | Goal_display_stalled
  | Goal_display_usage_limited
  | Goal_display_budget_limited
  | Goal_display_complete

let goal_display_status_label = function
  | Goal_display_active -> "active"
  | Goal_display_paused -> "paused"
  | Goal_display_stalled -> "stalled"
  | Goal_display_usage_limited -> "usage limited"
  | Goal_display_budget_limited -> "limited by budget"
  | Goal_display_complete -> "complete"

let goal_display_lines ~objective ~status ~elapsed_seconds
    ~tokens_used ~token_budget =
  [
    "Objective: " ^ objective;
    "Status: " ^ goal_display_status_label status;
    Printf.sprintf "Time: %s."
      (Codex_text.format_elapsed elapsed_seconds);
  ]
  @ (match token_budget with
     | Some budget ->
         [
           Printf.sprintf "Tokens: %s/%s."
             (Codex_status_card.format_tokens_compact tokens_used)
             (Codex_status_card.format_tokens_compact budget);
         ]
     | None -> [])

let goal_file_prefix = "Read the Codex goal objective file at "
let goal_file_suffix = " before continuing."
let goal_file_name = "goal-objective.md"
let goal_empty_error = "Goal objective must not be empty."

let goal_file_reference path =
  goal_file_prefix ^ path ^ goal_file_suffix

(* ---- hooks_rpc.rs ---- *)
type hook_trust_update = { hook_key : string; current_hash : string }

type hooks_list_target = Hooks_thread of string | Hooks_cwd of string

let hook_needs_review ~trusted_hash ~current_hash =
  trusted_hash <> Some current_hash

(* ---- ide_context.rs ---- *)
type ide_position = { line : int; character : int }
type ide_range = { range_start : ide_position; range_end : ide_position }

type ide_file = { file_label : string; file_path : string }

type ide_context = {
  active_file : (ide_file * ide_range * string) option;
  open_tabs : ide_file list;
}

let ide_context_prompt ctx =
  match ctx.active_file with
  | None -> ""
  | Some (file, range, selection) ->
      Printf.sprintf
        "# Context from my IDE setup:\nActive file: %s (lines %d-%d)\n%s"
        file.file_path range.range_start.line range.range_end.line
        selection

(* ---- image_decode.rs ---- *)
let max_preview_edge = 768

(* Fit image preview within MAX_PREVIEW_EDGE, keeping aspect. *)
let preview_size ~width ~height =
  let longest = max width height in
  if longest <= max_preview_edge then (width, height)
  else
    let scale = float_of_int max_preview_edge /. float_of_int longest in
    ( int_of_float (float_of_int width *. scale),
      int_of_float (float_of_int height *. scale) )

(* ---- live_call.rs / realtime_call.rs ---- *)
let live_call_model = "gpt-live-1.1-codex"

type call_backend = Backend_local | Backend_local_live
  | Backend_cloud

let voice_sign_in_note = "Sign in with ChatGPT to use voice chat."

(* ---- local_chatgpt_auth.rs ---- *)
type local_chatgpt_auth = {
  account_id : string;
  plan_type : string option;
}

let local_auth_errors =
  [
    "no local auth available";
    "local auth is not a ChatGPT login";
    "local ChatGPT auth is missing token data";
    "local ChatGPT auth is missing chatgpt account id";
  ]

(* ---- managed_new_thread_defaults.rs ---- *)
let managed_default_keys =
  [ "model"; "model_reasoning_effort"; "service_tier" ]

(* ---- managed_worktree_tool_specs.rs ---- *)
let worktree_tool_names =
  [ "create_worktree"; "get_worktree_creation_status"; "list_worktrees" ]

(* ---- motion.rs / shimmer.rs / summary_shimmer.rs /
        system_motion.rs / screen_reader.rs /
        screen_reader_windows.rs ---- *)
let loading_frame_interval_ms = 100

type motion_mode = Motion_animated | Motion_reduced

type reduced_motion_indicator = Indicator_hidden
  | Indicator_static_bullet

let loading_frames = [ "⠋"; "⠙"; "⠹"; "⠸"; "⠼"; "⠴"; "⠦"; "⠧"; "⠇"; "⠏" ]

let loading_glyph ~elapsed_ms ~mode =
  match mode with
  | Motion_reduced -> "•"
  | Motion_animated ->
      let idx =
        elapsed_ms / loading_frame_interval_ms
        mod List.length loading_frames
      in
      List.nth loading_frames idx

let shimmer_start_delay_ms = 600
let shimmer_sweep_seconds = 1.0
let shimmer_interval_seconds = 4.0
let shimmer_fade_seconds = 0.1
let shimmer_reveal_seconds = 0.74
let shimmer_soft_edge_columns = 2.0

let screen_reader_detection_timeout_ms = 450
let windows_narrator_process = "Narrator.exe"

(* Reduced motion / screen reader forces Motion_reduced. *)
let effective_motion ~configured_animations ~screen_reader
    ~system_reduced =
  if screen_reader || system_reduced || not configured_animations
  then Motion_reduced
  else Motion_animated

(* ---- multi_agents_history.rs ---- *)
type collab_cell = {
  collab_label : string;
  unresolved_missing : string list;
}

let collab_needs_names c = c.unresolved_missing <> []

(* ---- named_session_lookup.rs ---- *)
type session_collection = Collection_active | Collection_archived

type ambiguous_session_name =
  | Ambiguous_multiple
  | Ambiguous_paginated of string

(* ---- npm_registry.rs / updates.rs / updates_cache.rs /
        update_versions.rs / update_action.rs ---- *)
let npm_package_url = "https://registry.npmjs.org/@openai%2fcodex"
let homebrew_cask_api_url =
  "https://formulae.brew.sh/api/cask/codex.json"
let latest_release_url =
  "https://api.github.com/repos/openai/codex/releases/latest"
let version_filename = "version.json"

type version_info = {
  latest_version : string;
  last_checked_at : string;
  dismissed_version : string option;
}

let parse_version v =
  let v =
    if String.length v > 5 && String.sub v 0 5 = "rust-" then
      String.sub v 5 (String.length v - 5)
    else v
  in
  let v =
    if String.length v > 1 && v.[0] = 'v' then
      String.sub v 1 (String.length v - 1)
    else v
  in
  let core =
    match String.index_opt v '-' with
    | Some i -> String.sub v 0 i
    | None -> v
  in
  match String.split_on_char '.' core with
  | [ a; b; c ] -> (
      match
        (int_of_string_opt a, int_of_string_opt b, int_of_string_opt c)
      with
      | Some a, Some b, Some c -> Some (a, b, c)
      | _ -> None)
  | _ -> None

type server_version_notice_kind = Notice_older | Notice_different

let server_version_notice_kind ~client ~server =
  match (parse_version client, parse_version server) with
  | Some c, Some s ->
      if s = c then None
      else if s < c then Some Notice_older
      else Some Notice_different
  | _ -> if client = server then None else Some Notice_different

type update_action =
  | Update_daemon
  | Update_npm_global
  | Update_bun_global
  | Update_vite_plus_global
  | Update_pnpm_global
  | Update_brew
  | Update_standalone_unix
  | Update_standalone_windows

let update_action_command = function
  | Update_daemon -> [ "codex"; "update" ]
  | Update_npm_global -> [ "npm"; "install"; "-g"; "@openai/codex" ]
  | Update_bun_global -> [ "bun"; "install"; "-g"; "@openai/codex" ]
  | Update_vite_plus_global -> [ "vp"; "install"; "-g"; "@openai/codex" ]
  | Update_pnpm_global -> [ "pnpm"; "add"; "-g"; "@openai/codex" ]
  | Update_brew -> [ "brew"; "upgrade"; "--cask"; "codex" ]
  | Update_standalone_unix ->
      [
        "sh"; "-c";
        "s=$(curl -fsSL https://chatgpt.com/codex/install.sh) && CODEX_NON_INTERACTIVE=1 sh -c \"$s\"";
      ]
  | Update_standalone_windows -> [ "codex"; "update" ]

(* ---- open_in_codex.rs ---- *)
let open_in_codex_name = "open_in_codex"
let max_pending_documents = 32

(* ---- permission_discovery.rs ---- *)
let permission_not_available = "Not available on this server"
let permission_disabled_by_requirements = "Disabled by requirements"

let permission_cloud_note =
  "Cloud conversations use server-selected permissions."

(* ---- projectless.rs ---- *)
type projectless_defaults = {
  workspace_write : bool;
  prompt_windows_sandbox : bool;
  approval_policy : string option;
}

(* ---- reactive.rs ---- *)
let retained_reads = 8
let fresh_for_seconds = 15

type 'a snapshot = {
  snapshot_value : 'a option;
  completed_at_ms : int option;
}

let snapshot_is_fresh s now_ms =
  match s.completed_at_ms with
  | Some at -> now_ms - at < fresh_for_seconds * 1000
  | None -> false

let background_read_stopped = "Background read stopped"

(* ---- rendered_selection.rs / text_selection.rs ---- *)
let multi_click_interval_ms = 400

type selection_unit = Select_character | Select_word | Select_line

(* Click count within interval escalates unit. *)
let selection_unit_of_clicks clicks =
  match clicks with
  | 1 -> Select_character
  | 2 -> Select_word
  | _ -> Select_line

(* ---- security_setup.rs ---- *)
type security_notice = {
  notice_title : string;
  notice_description : string;
  action_label : string;
  action_url : string;
}

(* ---- service_tier_resolution.rs ---- *)
let normalize_service_tier = function
  | "fast_mode" -> "fast"
  | "ultrafast_mode" -> "ultrafast"
  | other -> other

type server_service_tiers = {
  fast_disabled : bool;
  ultrafast_disabled : bool;
}

let effective_service_tier tiers tier =
  match Option.map normalize_service_tier tier with
  | Some "fast" when tiers.fast_disabled -> None
  | Some "ultrafast" when tiers.ultrafast_disabled -> None
  | other -> other

(* ---- session_lock.rs / system_sleep.rs ---- *)
type sleep_state = { first_sleep_ms : int option;
                     started_ms : int option }

(* ---- session_logs.rs ---- *)
let session_log_target = "codex_tui"

(* ---- session_queue_commands.rs ---- *)
let jsonrpc_invalid_request = -32600
let jsonrpc_method_not_found = -32601
let thread_queue_add_method = "thread/queue/add"

let queue_unsupported_message server =
  Printf.sprintf
    "the %s does not support thread/queue/add; update or restart the %s"
    server server

(* ---- session_resume.rs / session_start.rs /
        unarchive_prompt.rs ---- *)
type resolve_cwd_outcome =
  | Resume_continue of string option
  | Resume_after_prompt of string
  | Resume_exit

let cwds_differ a b = a <> b

let guardian_resume_error parent_id =
  Printf.sprintf
    "Cannot resume a Guardian review thread.\nResume its parent session instead: codex resume %s"
    parent_id

type session_start_action = Start_resume | Start_fork

type session_start_outcome =
  | Started_session
  | Start_command_center
  | Start_exit

type unarchive_choice = Unarchive | Unarchive_cancel | Unarchive_quit

let unarchive_choice_label action = function
  | Unarchive -> "Unarchive and " ^ action
  | Unarchive_cancel -> "Cancel"
  | Unarchive_quit -> "Quit"

(* ---- session_state.rs ---- *)
type thread_session_state = {
  read_only_history : bool;
  thread_settings_confirmed : bool;
  daybreak_enabled : bool;
  state_thread_id : string;
  forked_from_id : string option;
}

let reviewer_label = function
  | "auto_review" -> "Approve for me"
  | _ -> "Ask for approval"

(* ---- shortcut_help.rs ---- *)
let shortcut_column_gap = 4

type shortcut_group = {
  group_title : string;
  entries : (string * string) list;
}

let shortcut_group_lines group =
  group.group_title
  :: List.map
       (fun (key, action) ->
         "  " ^ key
         ^ String.make shortcut_column_gap ' '
         ^ action)
       group.entries

(* ---- sidebar_image.rs / sidebar_tab_strip.rs ---- *)
let sidebar_tab_gap = 1
let sidebar_close_width = 3
let sidebar_min_tab_width = 12
let sidebar_max_tab_width = 22

type sidebar_tab =
  | Tab_chat of string
  | Tab_document of string
  | Tab_subagents

type tab_state = Tab_absent | Tab_active | Tab_inactive

let sidebar_tab_width ~available ~count =
  if count <= 0 then sidebar_max_tab_width
  else
    max sidebar_min_tab_width
      (min sidebar_max_tab_width (available / count))

(* ---- skills_helpers.rs ---- *)
let skill_match_score ~filter ~name =
  Codex_bottom_pane_small_views.mention_rank ~filter name

(* ---- startup_draft_handoff.rs / startup_draft_layout.rs /
        startup_preflight.rs / startup_presentation.rs /
        startup_recovery.rs ---- *)
let startup_draft_timeout =
  "Timed out waiting for terminal input to finish. Restart Codex and paste after startup."

let resuming_session_line = "  Resuming session…"
let forking_session_line = "  Forking session…"

let startup_preflight_files =
  [ "auth.json"; "config.toml"; "environments.toml" ]

type recovery_stage =
  | Recovery_startup
  | Recovery_handed_off
  | Recovery_submitted
  | Recovery_dispatched of string

let unsent_draft_note text = "\nUnsent draft:\n" ^ text ^ "\n"

(* ---- subscription.rs ---- *)
type subscription_display = Display_status | Display_analytics

(* SubscriptionDisplay::Analytics.label (subscription.rs):
   business plans collapse to Business, automation to
   Enterprise, edu plans to Education, unknown to Account;
   the rest matches the status label. *)
let subscription_label display plan =
  match (display, String.lowercase_ascii plan) with
  | Display_analytics, ("business" | "self_serve_business_prolite") ->
      "Business"
  | Display_analytics, "enterprise_cbp_automation" -> "Enterprise"
  | Display_analytics, ("education" | "edu" | "edu_plus" | "edu_pro") ->
      "Education"
  | Display_analytics, other
    when Codex_status_card.plan_type_display_name other = "Unknown" ->
      "Account"
  | _, other -> Codex_status_card.plan_type_display_name other

(* ---- terminal_size_telemetry.rs ---- *)
let terminal_columns_bucket cols =
  if cols < 40 then "under-40"
  else if cols < 80 then "40-79"
  else if cols < 120 then "80-119"
  else if cols < 240 then "120-239"
  else if cols < 480 then "240-479"
  else "480-and-up"

let terminal_rows_bucket rows =
  if rows < 15 then "under-15"
  else if rows < 24 then "15-23"
  else if rows < 40 then "24-39"
  else "120-and-up"

(* ---- terminal_visualization_instructions.rs ---- *)
let terminal_visualization_instructions =
  "- This surface is a terminal. When the formatting rules require a visual, include it as text."

(* ---- thread_color.rs / thread_label.rs / thread_links.rs ---- *)
type thread_label_style = Label_plain | Label_cloud

let thread_label_prefix = function
  | Label_plain -> ""
  | Label_cloud -> "☁️ "

let thread_link thread_id = "codex://threads/" ^ thread_id

(* ---- tool_output.rs ---- *)
let tool_preview_lines = 3
let max_preview_line_bytes = 16 * 1024

type tool_output_preview = {
  preview_lines : string list;
  omitted : int;
  full : bool;
}

let tool_output_preview_of output =
  let lines = String.split_on_char '\n' output in
  let n = List.length lines in
  if n <= tool_preview_lines then
    { preview_lines = lines; omitted = 0; full = true }
  else
    {
      preview_lines =
        List.filteri (fun i _ -> i < tool_preview_lines) lines;
      omitted = n - tool_preview_lines;
      full = false;
    }

let tool_preview_omitted_line omitted =
  let unit = if omitted = 1 then "line" else "lines" in
  Printf.sprintf "… +%d %s" omitted unit

(* ---- transcript_mode.rs / turn_tip.rs ---- *)
type transcript_mode = Transcript_owned | Transcript_terminal

type turn_tip = { tip_line : string }

(* ---- user_prompt.rs ---- *)
let request_heading = "## My request for Codex:"

(* Extract the request part after the IDE-context heading. *)
let extract_prompt_request message =
  let hl = String.length request_heading in
  let rec find i =
    if i + hl > String.length message then None
    else if String.sub message i hl = request_heading then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> (message, 0)
  | Some i ->
      let start = i + hl in
      let rest =
        String.sub message start (String.length message - start)
      in
      (String.trim rest, start)

(* ---- vim_search.rs ---- *)
type search_direction = Direction_forward | Direction_backward

type search_query = {
  query_text : string;
  query_direction : search_direction;
}

(* ---- windows_sandbox.rs ---- *)
type windows_sandbox_config = {
  mxc_selected : bool;
  sandbox_mode : string option;
}

let windows_sandbox_enabled c = c.sandbox_mode <> None

(* ---- workspace_messages.rs ---- *)
let workspace_headline_refresh_seconds = 5 * 60

type workspace_headline_result =
  | Headline_available of string option
  | Headline_feature_disabled

(* ---- worktree_browser.rs ---- *)
type worktree_owner =
  | Owner_none
  | Owner_unavailable of string
  | Owner_archived of string
  | Owner_resumable of string

type worktree_action =
  | Worktree_resume of string
  | Worktree_copy of string
  | Worktree_remove of string

let untitled_conversation = "Untitled conversation"
