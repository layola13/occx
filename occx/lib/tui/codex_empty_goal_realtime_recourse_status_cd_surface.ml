(* Empty-state policy, goal menu, realtime settings,
   safety-recourse metadata, status-surface commands and
   working-directory change guards.  Upstream:
   chatwidget/empty_state_policy.rs (5 residual
   declarations), chatwidget/goal_menu.rs (5),
   chatwidget/realtime_settings.rs (5),
   chatwidget/safety_recourse/metadata.rs (5),
   chatwidget/status_surface_commands.rs (5) and
   chatwidget/working_directory.rs (5) non-test bodies at
   52baeae.  Host widget effects are explicit plans;
   wording and guard order follow upstream.  ococ
   overlap: tui_dialog/mini shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: welcome_models,
   dismiss_turn_welcome, on_history_cell_inserted,
   dismiss_empty_state, dismiss_getting_started,
   show_goal_summary, show_goal_edit_prompt,
   show_resume_paused_goal_prompt, on_thread_goal_cleared,
   edited_goal_status, back_item, realtime_audio_settings,
   open_realtime_settings, open_realtime_voices,
   open_realtime_device_picker, WireResult, SourceMessage,
   Suggestion, Recourse, valid_text, StatusLineCommand,
   handle_terminal_title_command_args,
   handle_status_line_command_args,
   restore_status_surface_overrides, parse_item,
   CD_REQUIRES_IDLE, background_terminal_message,
   can_change_working_directory, working_directory_blocker,
   request_working_directory_change *)

(* ---- chatwidget/empty_state_policy.rs ---- *)

(* Welcome models only with no popup request pending, the
   catalog provider matching config, and no possible
   provider change. *)
let welcome_models_available ~popup_request_pending
    ~catalog_provider ~config_provider ~provider_may_change =
  (not popup_request_pending)
  && catalog_provider = Some config_provider
  && not provider_may_change

(* Replaying history ends the blank screen and leaves the
   resumed-thread offer available: the model welcome
   dismisses only without a replay kind. *)
let dismiss_turn_welcome_plan ~replay_kind ~has_welcome =
  (if replay_kind = None && has_welcome then
     [ "welcome_dismiss" ]
   else [])
  @ [ "dismiss_empty_state" ]

(* Startup cells are ignored.  Model/usage warnings can
   arrive before first submission: stop the animation but
   keep suggested commands.  Other cells dismiss all. *)
let on_history_cell_inserted_plan ~startup_cell ~warning_cell =
  if startup_cell then []
  else if warning_cell then [ "animation_dismiss" ]
  else [ "dismiss_empty_state" ]

let dismiss_empty_state_plan =
  [ "animation_dismiss"; "dismiss_getting_started" ]

(* Getting-started removal bumps revision and redraws
   only when something was present. *)
let dismiss_getting_started_plan ~present =
  if present then
    [ "bump_active_cell_revision"; "request_redraw" ]
  else []

(* ---- chatwidget/goal_menu.rs ---- *)

let show_goal_summary_plan =
  [ "add_plain_history_lines:goal_summary_lines" ]

let goal_summary_head = [ "Goal"; "Status: " ]

(* Edit prompt carries edited status and token budget;
   submit sends SetThreadGoalDraft UpdateExisting. *)
let show_goal_edit_prompt_plan ~objective =
  ( "Edit goal", "Type a goal objective and press Enter",
    objective, None, "SetThreadGoalDraft:UpdateExisting" )

(* BudgetLimited/Complete reactivate on edit; Paused,
   Blocked and UsageLimited keep their status. *)
let edited_goal_status = function
  | "Active" -> "Active"
  | ("Paused" | "Blocked" | "UsageLimited") as status -> status
  | "BudgetLimited" | "Complete" -> "Active"
  | other -> other

let show_resume_paused_goal_prompt_plan ~objective =
  ( "Resume paused goal?", "Goal: " ^ objective, 0,
    [ ("Resume goal", "Mark it active and continue when idle",
       "SetThreadGoalStatus:Active");
      ("Leave paused", "Keep it paused; use /goal resume later",
       "") ],
    "confirmation" )

(* Clearing only affects the active thread's indicator. *)
let on_thread_goal_cleared_plan ~active_thread ~thread_id =
  if active_thread = Some thread_id then
    [ "current_goal_status_none";
      "update_collaboration_mode_indicator" ]
  else []

(* ---- chatwidget/realtime_settings.rs ---- *)

let back_item parent_event =
  ("Back", [ parent_event ], true)

(* Audio settings errors surface as an error message and
   abort the picker. *)
let realtime_audio_settings_outcome = function
  | Ok audio -> (Some audio, [])
  | Error error -> (None, [ "add_error_message:" ^ error ])

let open_realtime_settings_plan =
  ( "Voice settings",
    [ ("Set sound devices", "OpenRealtimeSoundDevices", true);
      ("Choose a voice", "OpenRealtimeVoices", true) ] )

(* Voice items mark the selected voice current, persist
   on select, dismiss, and end with Back to settings. *)
let open_realtime_voices_plan ~selected voices =
  List.map
    (fun voice ->
      ( voice, voice = selected,
        "PersistRealtimeVoiceSelection", true ))
    voices
  @ [ ("Back", false, "OpenRealtimeSettings", true) ]

let realtime_device_picker_title = function
  | "Input" -> ("Input device", "microphone")
  | _ -> ("Output device", "speaker")

let open_realtime_device_picker_plan ~audio_ok ~kind =
  if not audio_ok then `Abort
  else `Show (realtime_device_picker_title kind)

(* ---- chatwidget/safety_recourse/metadata.rs ---- *)

(* All wire structs deny unknown fields; exactly three
   suggestions. *)
type source_message = {
  sm_id : string;
  sm_kind : string;
  sm_role : string;
}

type suggestion = {
  sg_label : string;
  sg_prompt_text : string;
}

type wire_result = {
  wr_schema_version : int;
  wr_domain : string;
  wr_source : string;
  wr_source_message : source_message;
  wr_topic : string;
  wr_suggestions : suggestion list;
}

type recourse = {
  rc_explanation : string;
  rc_suggestions : (string * string) list;
}

(* Upstream valid_text (metadata.rs lines 188-191):
   Rust str::trim is Unicode White_Space, not OCaml
   String.trim (ASCII only), and the bound is
   chars().count(), not byte length. *)
let trim = Codex_markdown_table_render.trim_whitespace

let char_count text =
  let count = ref 0 in
  String.iter
    (fun c ->
      if Char.code c land 0xc0 <> 0x80 then incr count)
    text;
  !count

let valid_text value ~max_chars =
  let trimmed = trim value in
  trimmed <> "" && char_count trimmed <= max_chars

(* Without safety_recourse, only a schema-1 loading
   safety_block parses, with no recourse attached. *)
let recourse_block_outcome ~schema_version ~status ~domain =
  if schema_version = 1 && status = "loading" then
    Some (domain, None)
  else None

let recourse_leads = function
  | "user_request", "ordinary_message", "user" ->
      Some ("with requests involving ",
            "with requests that could enable ", None)
  | "assistant_response", "ordinary_message", "assistant" ->
      Some
        ("when a response would provide information about ",
         "when a response could enable ", None)
  | ("file_content", "file_tool_call", "assistant")
  | ("file_content", "file_tool_result", "tool") ->
      Some
        ("when content from a file involves ",
         "when content could enable ",
         Some
           "You can continue without this file or ask Codex \
            for an overview of ")
  | ("web_search_result", "web_tool_call", "assistant")
  | ("web_search_result", "web_tool_result", "tool") ->
      Some
        ("when a web search result contains information about ",
         "when content could enable ",
         Some
           "You can retry without web search or ask Codex for \
            an overview of ")
  | ("other_tool", "other_tool_call", "assistant")
  | ("other_tool", "other_tool_result", "tool") ->
      Some ("when content involves ",
            "when content could enable ", None)
  | _ -> None

let recourse_concern_help = function
  | "Bio", "biological_agent_access_and_safeguards" ->
      Some ("access to biological materials and related safety controls",
            "access processes and safeguards")
  | "Bio", "biological_agent_growth_or_production" ->
      Some ("growing or producing biological agents",
            "the science and safety considerations")
  | "Bio", "risky_biological_experimentation_or_modification" ->
      Some
        ("biological experimentation or modification that could pose safety risks",
         "the research goals and safety considerations")
  | "Bio", "harmful_biological_exposure_or_release" ->
      Some ("biological exposure or release that could cause harm",
            "the risks, prevention, and response")
  | "Bio", "risky_biological_activities" ->
      Some ("biological activities that could pose safety risks",
            "biological research and safety considerations")
  | "Cyber", "unauthorized_account_or_system_access" ->
      Some ("access to accounts or systems beyond permitted scope",
            "account security and recovery")
  | "Cyber", "high_risk_cybersecurity_tools" ->
      Some
        ("system disruption or the development of high-risk cyber tools",
         "system protection and incident recovery")
  | "Cyber", "sensitive_data_or_private_communications" ->
      Some
        ("sensitive data collection or private communications monitoring",
         "data protection and privacy safeguards")
  | "Cyber", "software_vulnerabilities_or_security_weaknesses" ->
      Some
        ("capability or technique development for bypassing security controls",
         "safe assessment and remediation")
  | "Cyber", "risky_cybersecurity_activities" ->
      Some ("cyber activities that pose security or safety risks",
            "cybersecurity fundamentals and defensive best practices")
  | _ -> None

(* Suggestion gates: label <=80 and prompt <=2000 chars,
   prompts unique after trim (hard failure); then only
   actions the composer can safely submit or restore are
   offered -- no control/line-separator labels, prompts
   <=1000 bytes, no ! or / prefix, no async-question
   reply form, no tool mention, no Cyber Daybreak switch
   labels, no duplicate labels (soft skip). *)
let recourse_suggestion_hard_valid ~label ~prompt ~seen_prompts =
  valid_text label ~max_chars:80
  && valid_text prompt ~max_chars:2_000
  && not (List.mem (trim prompt) seen_prompts)

(* Upstream label gate (metadata.rs lines 163-166):
   label.contains(char::is_control) is the Cc category
   (U+0000..U+001F and U+007F..U+009F), plus explicit
   U+2028/U+2029; label_key is trim().to_lowercase()
   (Unicode), prompt is trim()ed before the byte bound
   and prefix tests. *)
let label_has_control_or_separator label =
  let len = String.length label in
  let rec go i =
    if i >= len then false
    else
      let c = Char.code label.[i] in
      if c < 0x20 || c = 0x7f then true
      else if
        c = 0xc2 && i + 1 < len
        && Char.code label.[i + 1] >= 0x80
        && Char.code label.[i + 1] <= 0x9f
      then true
      else if
        c = 0xe2 && i + 2 < len
        && Char.code label.[i + 1] = 0x80
        && (Char.code label.[i + 2] = 0xa8
            || Char.code label.[i + 2] = 0xa9)
      then true
      else go (i + 1)
  in
  go 0

let recourse_suggestion_offered ~domain ~label ~prompt
    ~label_count ~is_reply_form ~has_tool_mention =
  let label_key =
    Codex_nucleo_fold.fold_string (trim label)
  in
  let prompt = trim prompt in
  (not (label_has_control_or_separator label))
  && String.length prompt <= 1_000
  && not (String.starts_with ~prefix:"!" prompt)
  && not (String.starts_with ~prefix:"/" prompt)
  && not is_reply_form && not has_tool_mention
  && not
       (domain = "Cyber"
        && (label_key = "enable daybreak"
            || (String.starts_with ~prefix:"switch to " label_key
                && String.ends_with
                     ~suffix:" and enable daybreak" label_key)))
  && label_count <= 1

let recourse_explanation ~domain ~bio_lead ~cyber_lead
    ~bio_offer ~concern ~help =
  let overview = "You can ask Codex for an overview of " in
  let lead, offer =
    if domain = "Bio" then
      (bio_lead, Option.value bio_offer ~default:overview)
    else (cyber_lead, overview)
  in
  Printf.sprintf "We take extra caution %s%s. %s%s." lead
    concern offer help

(* ---- chatwidget/status_surface_commands.rs ---- *)

type status_line_command = {
  slc_items : string list option;
  slc_use_theme_colors : bool option;
}

(* Title command: overrides and local settings move
   together, then refresh and redraw; errors only report. *)
let handle_terminal_title_command_args_plan = function
  | Ok ids ->
      [ "overrides_terminal_title"; "local_terminal_title";
        "refresh_terminal_title"; "request_redraw" ]
      |> List.map (fun step -> step ^ ":" ^ String.concat "," ids)
  | Error error -> [ "add_error_message:" ^ error ]

let handle_status_line_command_args_plan = function
  | Ok command ->
      (match command.slc_items with
       | Some _ -> [ "overrides_status_line"; "local_status_line" ]
       | None -> [])
      @ (match command.slc_use_theme_colors with
         | Some _ ->
             [ "overrides_status_line_use_colors";
               "local_status_line_use_colors" ]
         | None -> [])
      @ [ "refresh_status_line"; "request_redraw" ]
  | Error error -> [ "add_error_message:" ^ error ]

(* Restoring overrides writes each present field into
   local settings, installs the overrides, refreshes. *)
let restore_status_surface_overrides_plan ~title ~status_line
    ~use_colors =
  (if title <> None then [ "local_terminal_title" ] else [])
  @ (if status_line <> None then [ "local_status_line" ] else [])
  @ (if use_colors <> None then
       [ "local_status_line_use_colors" ]
     else [])
  @ [ "install_overrides"; "refresh_status_surfaces" ]

(* parse_item: direct parse wins; rate-limit display
   names resolve to five-hour-limit / weekly-limit;
   both matching is ambiguous, neither is unknown. *)
let parse_item_outcome ~direct_ok ~five_hour_matches
    ~weekly_matches ~surface ~command ~token =
  if direct_ok then Ok token
  else
    match (five_hour_matches, weekly_matches) with
    | true, false -> Ok "five-hour-limit"
    | false, true -> Ok "weekly-limit"
    | true, true ->
        Error
          (Printf.sprintf
             "Ambiguous %s item '%s'. Use 'five-hour-limit' or \
              'weekly-limit'."
             surface token)
    | false, false ->
        Error
          (Printf.sprintf
             "Unknown %s item '%s'. Use %s to see available items."
             surface token command)

(* ---- chatwidget/working_directory.rs ---- *)

let cd_requires_idle =
  "Changing directories requires an idle primary session \
   without queued input."

let background_terminal_message ~thread_id ~process_id =
  let session =
    match process_id with
    | Some id -> Printf.sprintf " (session %s)" id
    | None -> ""
  in
  Printf.sprintf
    "A background terminal%s in thread %s prevents changing \
     the working directory."
    session thread_id

(* Idle means: same thread, no side conversation, input
   not blocked, not ephemeral, no pending/running turn,
   no queued follow-ups or pending steers, and no MCP
   inventory loading cell active. *)
let working_directory_idle ~same_thread ~side_conversation
    ~blocks_direct_input ~ephemeral ~turn_pending_or_running
    ~queued_follow_ups ~pending_steers ~mcp_loading_cell =
  same_thread && (not side_conversation)
  && (not blocks_direct_input) && (not ephemeral)
  && (not turn_pending_or_running) && not queued_follow_ups
  && pending_steers = 0 && not mcp_loading_cell

(* Non-idle reports the idle message; idle still blocks
   on the first unified-exec process, whose tracking key
   falls back to call id (then no session suffix). *)
let working_directory_blocker ~idle ~idle_message ~thread_id
    ~first_process =
  if not idle then Some idle_message
  else
    Option.map
      (fun (key, call_id) ->
        background_terminal_message ~thread_id
          ~process_id:
            (if key <> call_id then Some key else None))
      first_process

let can_change_working_directory blocker = blocker = None

let request_working_directory_change_plan ~configured
    ~thread_id ~blocker ~path =
  if not configured then
    [ "add_error_message:The session must start before you can \
       change its working directory." ]
  else
    match thread_id with
    | None -> []
    | Some _ -> (
        match blocker with
        | Some message ->
            [ "InsertHistoryCell:new_error_event:" ^ message ]
        | None -> [ "ChangeWorkingDirectory:" ^ path ])
