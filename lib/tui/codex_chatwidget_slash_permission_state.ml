(* ChatWidget slash dispatch + permission selection state
   (unit-test tui round six).  Upstream:
   chatwidget/slash_dispatch.rs (dispatch gates, queued
   slash submit + drain table, goal/usage/raw/mcp/keymap/
   pets/session-confirmation arms, local-recall rule),
   chatwidget/permissions_menu.rs (try_select_permission_
   profile, auto-review availability, popup item order),
   chatwidget/permission_popups.rs (preset_matches_current,
   full-access confirmation), chatwidget/status_surfaces.rs
   (pull_request_lookup) and slash_dispatch.rs
   local_workspace_permissions / diff_permission_profile.
   Previously occx had the command table + feature gating
   (codex_slash / codex_slash_command_gating) and the
   permission discovery reducer
   (codex_clipboard_permission_surface) but no executable
   dispatch gate: a disabled-pets, side-conversation,
   review-mode or task-blocked command still resolved to
   its action (fail-open), queued slash had no drain
   table, and permission profile selection had no
   unknown/disabled/auto-review rejection.  This module
   is that executable surface.  ococ overlap registered
   only; no replacement. *)

let trim = Codex_markdown_table_render.trim_whitespace
let lower = String.lowercase_ascii

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* ---- dispatch gates (slash_dispatch.rs) ---- *)

type source = Live | Queued | Queued_persistent

type task_context = {
  turn_running_or_admitted : bool;
  agent_turn_running : bool;
  review_mode : bool;
  task_running : bool; (* bottom_pane.is_task_running *)
  mcp_startup_pending : bool;
  user_turn_pending_start : bool;
  has_pending_submission : bool;
  pending_image_submission : bool;
  read_only_history : bool;
  has_thread : bool;
  ephemeral : bool;
  blocks_direct_input : bool;
  persistent_turn : bool;
  composer_has_local_images : bool;
  composer_has_remote_images : bool;
  has_queued_follow_ups : bool;
  suppress_queue_autosend : bool;
}

let idle_task =
  { turn_running_or_admitted = false; agent_turn_running = false;
    review_mode = false; task_running = false;
    mcp_startup_pending = false; user_turn_pending_start = false;
    has_pending_submission = false; pending_image_submission = false;
    read_only_history = false; has_thread = true; ephemeral = false;
    blocks_direct_input = false; persistent_turn = false;
    composer_has_local_images = false;
    composer_has_remote_images = false; has_queued_follow_ups = false;
    suppress_queue_autosend = false }

let user_turn_pending_or_running ctx =
  ctx.user_turn_pending_start || ctx.agent_turn_running

(* slash_command_blocked_by_active_task *)
let blocked_by_active_task ctx source (cmd : Codex_slash.command) =
  if cmd.switches_session then
    let busy = ctx.turn_running_or_admitted || ctx.review_mode in
    let resumable =
      ctx.agent_turn_running && ctx.has_thread && not ctx.ephemeral
    in
    ctx.has_pending_submission || ctx.pending_image_submission
    || (busy && (not ctx.read_only_history) && not resumable)
  else if source = Live && Codex_slash.queues_during_task cmd then
    if ctx.blocks_direct_input || ctx.persistent_turn then true
    else if cmd.variant = "Review" then
      if user_turn_pending_or_running ctx then
        ctx.composer_has_local_images || ctx.composer_has_remote_images
      else ctx.has_queued_follow_ups
    else false
  else
    ((not (Codex_slash.available_during_task cmd))
     && (ctx.agent_turn_running || ctx.review_mode
         || (ctx.task_running
             && ((not ctx.mcp_startup_pending)
                 || ctx.user_turn_pending_start))))
    || (cmd.variant = "Cd" && ctx.user_turn_pending_start)
    || (cmd.variant = "Export" && ctx.suppress_queue_autosend)

type gate_context = {
  task : task_context;
  pets_enabled : bool;
  side_conversation : bool;
}

type gate =
  | Gate_dispatch
  | Gate_silent (* pets disabled: return, no message *)
  | Gate_error of string

let side_unavailable_hint =
  "Press Ctrl+C to return to the main thread first."

(* dispatch_command_from_source prelude, in upstream order:
   pets, side conversation, side/btw in review, task block
   (incl. Resume while running). *)
let dispatch_gate ctx source (cmd : Codex_slash.command) =
  if cmd.variant = "Pets" && not ctx.pets_enabled then Gate_silent
  else if ctx.side_conversation
          && not cmd.available_in_side_conversation then
    Gate_error
      (Printf.sprintf "'/%s' is unavailable in side conversations. %s"
         cmd.command side_unavailable_hint)
  else if (cmd.variant = "Side" || cmd.variant = "Btw")
          && ctx.task.review_mode then
    Gate_error
      (Printf.sprintf "'/%s' is unavailable while code review is running."
         cmd.command)
  else if blocked_by_active_task ctx.task source cmd
          || (cmd.variant = "Resume" && ctx.task.agent_turn_running)
  then
    Gate_error
      (Printf.sprintf "'/%s' is disabled while a task is in progress."
         cmd.command)
  else Gate_dispatch

(* Live dispatch of a queues-during-task / session-switching
   command while a turn runs queues "/name" for later
   instead of running now. *)
let live_dispatch_queues ctx (cmd : Codex_slash.command) =
  Codex_slash.requires_dispatch_validation cmd
  && Codex_slash.queues_during_task cmd
  && user_turn_pending_or_running ctx.task

(* Local recall: recognized slash input (bare, inline,
   usage-error, unavailable, no-op stub) is recorded after
   dispatch; an unrecognized command is not. *)
let recorded_in_local_recall text =
  match Codex_slash.parse_input text with
  | Codex_slash.Bare _ | Codex_slash.With_args _ -> true
  | Codex_slash.Unknown _ | Codex_slash.Not_a_command -> false

(* Ctrl+D quits only with no modal/popup open. *)
let ctrl_d_quits ~modal_open = not modal_open

(* ---- queued slash submit + drain table ---- *)

type drain = Drain_continue | Drain_stop

let continue_variants =
  [ "Ide"; "Status"; "Daemon"; "Rc"; "Pwd"; "Usage"; "DebugConfig";
    "Ps"; "Stop"; "MemoryDrop"; "MemoryUpdate"; "Mcp"; "Apps";
    "Plugins"; "Rollout"; "Copy"; "Raw"; "Vim"; "Daybreak"; "Diff";
    "App"; "Rename"; "Voice"; "Recap"; "TestApproval" ]

type drain_context = {
  pending_or_running : bool;
  modal_or_popup_active : bool;
  active_view_is_status : bool;
  has_thread : bool;
  can_change_working_directory : bool;
  managed_worktree_available : bool;
  side_conversation : bool;
}

let idle_drain =
  { pending_or_running = false; modal_or_popup_active = false;
    active_view_is_status = false; has_thread = true;
    can_change_working_directory = true;
    managed_worktree_available = true; side_conversation = false }

(* queued_command_drain_result *)
let queued_drain_result ctx (cmd : Codex_slash.command) =
  if ctx.pending_or_running
     || (ctx.modal_or_popup_active && not ctx.active_view_is_status)
  then Drain_stop
  else if List.mem cmd.variant continue_variants then Drain_continue
  else if cmd.variant = "Cd" then
    if ctx.has_thread && ctx.can_change_working_directory then
      Drain_stop
    else Drain_continue
  else if cmd.variant = "Worktree" then
    if ctx.managed_worktree_available then Drain_stop else Drain_continue
  else if (cmd.variant = "Goal" || cmd.variant = "Persistent")
          && ctx.side_conversation then Drain_continue
  else Drain_stop

type queued_submit =
  | Queued_dispatch_bare of Codex_slash.command * drain
  | Queued_dispatch_args of Codex_slash.command * string * drain
  | Queued_service_tier of string (* tier name; drain Continue *)
  | Queued_literal of string (* submit as user message; Stop *)
  | Queued_unrecognized of string (* info message; Continue *)
  | Queued_persistent_unavailable (* error; Continue *)

(* submit_queued_slash_prompt classification.  [flags] is
   the current builtin flags; a plain queued command has
   persistent_command_description cleared by the caller so
   a catalog refresh cannot turn it into a persistent
   alias.  [plan_active] is active_mode_kind = Plan. *)
let queued_slash_submit ~persistent_action ~persistent_available
    ~plan_active ~drain_ctx flags tiers text =
  if persistent_action && not persistent_available then
    Queued_persistent_unavailable
  else
    match Codex_slash_command_gating.parse_slash_name text with
    | None -> Queued_literal text
    | Some (name, rest) ->
        if String.contains name '/' then Queued_literal text
        else
          let flags =
            if persistent_action then flags
            else
              { flags with
                Codex_slash_command_gating
                .persistent_command_description = None }
          in
          (match
             Codex_slash_command_gating.find_slash_command name flags
               tiers
           with
           | None -> Queued_unrecognized name
           | Some (Codex_slash_command_gating.Service_tier tier) ->
               if rest = "" then
                 Queued_service_tier
                   tier.Codex_slash_command_gating.tier_name
               else Queued_literal text
           | Some (Codex_slash_command_gating.Builtin cmd) ->
               if rest = "" then
                 let drain =
                   if cmd.variant = "Resume" then Drain_stop
                   else if cmd.variant = "Plan" && plan_active then
                     Drain_continue
                   else queued_drain_result drain_ctx cmd
                 in
                 Queued_dispatch_bare (cmd, drain)
               else if not cmd.supports_inline_args then
                 Queued_literal text
               else
                 Queued_dispatch_args
                   (cmd, trim rest, queued_drain_result drain_ctx cmd))

let unrecognized_message name =
  Printf.sprintf
    "Unrecognized command '/%s'. Type \"/\" for a list of supported \
     commands."
    name

(* ---- goal ---- *)

type goal_action =
  | Goal_feature_off
  | Goal_open_menu
  | Goal_usage of string (* hint *)
  | Goal_clear
  | Goal_edit
  | Goal_set_status of string (* "paused" | "active" *)
  | Goal_set_draft of string (* objective, ConfirmIfExists *)
  | Goal_queue_for_thread_start of string (* "/goal objective" *)

let goal_usage_hint = "Example: /goal improve benchmark coverage"

(* Bare /goal and inline /goal <args>, traditional goals
   (persistent mode handled by its own surface). *)
let goal_dispatch ~feature_enabled ~has_thread ~live args =
  let trimmed = trim args in
  if not feature_enabled then Goal_feature_off
  else if trimmed = "" then
    if has_thread then Goal_open_menu else Goal_usage goal_usage_hint
  else
    match lower trimmed with
    | "edit" -> Goal_edit
    | ("clear" | "pause" | "resume") as control ->
        if not has_thread then
          Goal_usage
            "The session must start before you can change a goal."
        else if control = "clear" then Goal_clear
        else if control = "pause" then Goal_set_status "paused"
        else Goal_set_status "active"
    | _ ->
        if has_thread then Goal_set_draft args
        else if live then Goal_queue_for_thread_start ("/goal " ^ args)
        else
          Goal_usage
            "The session must start before you can set a goal."

(* ---- usage ---- *)

type usage_context = {
  member_usage_hidden : bool;
  requires_openai_auth : bool;
  quota_source_is_account : bool;
  available : bool;
}

type usage_action =
  | Usage_open_menu
  | Usage_open_view of string (* daily | weekly | cumulative *)
  | Usage_error of string

let usage_unavailable_message ctx =
  if ctx.member_usage_hidden then "Usage analytics are unavailable."
  else if ctx.requires_openai_auth && ctx.quota_source_is_account then
    "Sign in with ChatGPT to use /usage."
  else "/usage is unavailable for this provider. Use /status to check usage."

let usage_dispatch ctx args =
  if not ctx.available then Usage_error (usage_unavailable_message ctx)
  else
    let trimmed = trim args in
    if trimmed = "" then Usage_open_menu
    else if List.mem trimmed [ "daily"; "weekly"; "cumulative" ] then
      Usage_open_view trimmed
    else if ctx.member_usage_hidden then Usage_error "Usage: /usage"
    else Usage_error "Usage: /usage [daily|weekly|cumulative]"

(* ---- inline-arg arms with verbatim usage errors ---- *)

type inline_action =
  | Inline_error of string
  | Inline_info of string
  | Inline_event of string (* AppEvent tag with payload folded in *)
  | Inline_toggle_raw of bool
  | Inline_select_pet of string
  | Inline_pet_disabled

let raw_dispatch args =
  match lower (trim args) with
  | "" -> Inline_toggle_raw true (* bare toggles; caller flips *)
  | "on" -> Inline_toggle_raw true
  | "off" -> Inline_toggle_raw false
  | _ -> Inline_error "Usage: /raw [on|off]"

let pwd_dispatch ~cwd args =
  if trim args = "" then
    Inline_info ("Current working directory: " ^ cwd)
  else Inline_error "Usage: /pwd"

let rc_dispatch args =
  if trim args = "" then Inline_event "RemoteControlMenu"
  else
    Inline_error "Open /rc and choose Disable to turn off remote control."

let keymap_dispatch args =
  match lower (trim args) with
  | "" -> Inline_event "OpenKeymapPicker"
  | "debug" -> Inline_event "OpenKeymapDebug"
  | _ -> Inline_error "Usage: /keymap [debug]"

let voice_dispatch args =
  match lower (trim args) with
  | "" -> Inline_event "VoiceControlToggle"
  | "settings" -> Inline_event "OpenRealtimeSettings"
  | "mute" -> Inline_event "VoiceControlMute"
  | "stop" -> Inline_event "VoiceControlStop"
  | _ -> Inline_error "Usage: /voice [settings|mute|stop]"

let mcp_dispatch ~has_thread args =
  let trimmed = trim args in
  if trimmed = "" then Inline_event "McpOutputToolsAndAuthOnly"
  else if lower trimmed = "verbose" then Inline_event "McpOutputFull"
  else
    match String.index_opt trimmed ' ' with
    | Some i
      when lower (String.sub trimmed 0 i) = "login"
           && trim
                (String.sub trimmed (i + 1)
                   (String.length trimmed - i - 1))
              <> "" ->
        let name =
          trim
            (String.sub trimmed (i + 1) (String.length trimmed - i - 1))
        in
        if has_thread then Inline_event ("StartMcpLogin:" ^ name)
        else Inline_error "MCP sign-in requires an active session."
    | _ ->
        Inline_error
          "Usage: /mcp [verbose | login <name> [--environment <id>]]"

let pets_dispatch args =
  let trimmed = trim args in
  if trimmed = "" then Inline_event "OpenPetsPicker"
  else if
    List.mem (lower trimmed)
      [ "disable"; "disabled"; "hide"; "hidden"; "off"; "none" ]
  then Inline_pet_disabled
  else Inline_select_pet trimmed

let export_dispatch ~pending_or_running args =
  let trimmed = trim args in
  if trimmed = "" then Inline_event "ShowTranscriptExportPopup"
  else
    Inline_event
      (Printf.sprintf "ExportTranscript:loaded_only=%b:%s"
         pending_or_running trimmed)

let resume_dispatch args =
  let trimmed = trim args in
  if trimmed = "" then Inline_event "OpenResumePicker"
  else Inline_event ("ResumeSessionByIdOrName:" ^ args)

let rename_dispatch ~allowed args =
  let trimmed = trim args in
  if trimmed = "" then Inline_event "ShowRenamePrompt"
  else if not allowed then Inline_error "rename-not-allowed"
  else Inline_event ("SetThreadName:" ^ trimmed)

(* ---- bare arms: session / confirmation / misc ---- *)

type confirmation = {
  title : string;
  warning : string;
  cancel : string;
  confirm : string;
  description : string;
  wait_for_picker : bool;
}

type bare_action =
  | Bare_event of string
  | Bare_error of string
  | Bare_info of string
  | Bare_confirmation of confirmation
  | Bare_silent

(* Archive/Delete/Logout: logout while idle is direct;
   otherwise a full confirmation, queue held while the
   turn runs. *)
let session_confirmation variant ~task_running ~pending_or_running
    ~side_conversation ~has_thread =
  match variant with
  | "Archive" ->
      if side_conversation then
        if has_thread then Bare_event "RequestSideArchive"
        else Bare_silent
      else
        Bare_confirmation
          { title = "Archive this session?";
            warning =
              (if task_running then
                 "This will stop the current turn and archive the session."
               else "Are you sure? This will archive the current session");
            cancel = "No, don't archive"; confirm = "Yes, archive";
            description = "Archive this session now";
            wait_for_picker = false }
  | "Logout" when not pending_or_running -> Bare_event "Logout"
  | "Logout" ->
      Bare_confirmation
        { title = "Log out of Codex?";
          warning = "This will exit Codex and may stop the current turn.";
          cancel = "No, stay signed in"; confirm = "Yes, log out";
          description = "Sign out and exit Codex";
          wait_for_picker = pending_or_running }
  | "Delete" ->
      Bare_confirmation
        { title = "Delete this session?";
          warning =
            (if pending_or_running then
               "Stops the current turn and deletes this session, \
                subagents and saved side chats. Cannot be undone."
             else
               "Also deletes subagents and saved side chats. Cannot be \
                undone.");
          cancel = "No, keep this session";
          confirm = "Yes, delete and return to command center";
          description = "Permanently delete this session now";
          wait_for_picker = pending_or_running }
  | _ -> Bare_silent

let bare_dispatch variant ~has_thread ~blocks_direct_input
    ~rollout_path =
  match variant with
  | "Compact" ->
      if blocks_direct_input then
        Bare_error "parent-owned-input"
      else Bare_event "Compact"
  | "Recap" ->
      if has_thread then Bare_event "GenerateRecap"
      else
        Bare_error "Session is still starting; try /recap again in a moment."
  | "App" ->
      if has_thread then Bare_event "OpenDesktopThread"
      else
        Bare_error "Session is still starting; try /app again in a moment."
  | "Side" | "Btw" ->
      if has_thread then Bare_event "StartSide"
      else
        Bare_error
          (Printf.sprintf "'/%s' is unavailable before the session starts."
             (lower variant))
  | "Quit" | "Exit" -> Bare_event "ExitShutdownFirst"
  | "Stop" -> Bare_event "CleanBackgroundTerminals"
  | "Clear" -> Bare_event "ClearUi"
  | "MemoryDrop" | "MemoryUpdate" ->
      Bare_info "Memory maintenance: Not available in TUI yet."
  | "Rollout" ->
      (match rollout_path with
       | Some path -> Bare_info ("Current rollout path: " ^ path)
       | None -> Bare_info "Rollout path is not available yet.")
  | "Permissions" -> Bare_event "OpenPermissionsPopupHoldQueue"
  | "Review" -> Bare_event "OpenReviewPopupWaitForPicker"
  | _ -> Bare_event ("Dispatch:" ^ variant)

(* ---- permission profile selection ---- *)

type profile_entry = { profile_id : string; allowed : bool }

type selection = {
  selected_profile_id : string;
  approval_policy : string option;
  reviewer : string option;
  display_label : string;
}

type select_result =
  | Select_ok of selection * bool (* needs full-access confirmation *)
  | Select_rejected of string

let approve_for_me_unavailable =
  "Approve for me is unavailable. Run `/permissions` to see available \
   profiles."

let preset_of_profile = function
  | ":read-only" -> Some ("read-only", "Read Only", "on-request")
  | ":workspace" -> Some ("auto", "Ask for approval", "on-request")
  | ":danger-full-access" ->
      Some ("full-access", "Full Access", "never")
  | _ -> None

(* try_select_permission_profile: alias resolution,
   unknown/disabled/auto-review rejection (fail-closed),
   display label, full-access always confirms.  [disabled]
   is discovery.disabled_reason for the resolved profile. *)
let try_select_permission_profile ~guardian_enabled ~profiles ~disabled
    ~requested_policy ~requested_reviewer profile_id =
  let reviewer =
    match profile_id with
    | ":approve-for-me" -> "auto_review"
    | _ -> "user"
  in
  if profile_id = ":approve-for-me" && not guardian_enabled then
    Select_rejected approve_for_me_unavailable
  else
    let resolved =
      match profile_id with
      | ":ask-for-approval" | ":approve-for-me" -> ":workspace"
      | id -> id
    in
    match List.find_opt (fun p -> p.profile_id = resolved) profiles with
    | None ->
        Select_rejected
          (Printf.sprintf
             "Unknown permission profile `%s`. Run `/permissions` to see \
              available profiles."
             resolved)
    | Some _ ->
        let preset = preset_of_profile resolved in
        let approval_policy =
          match requested_policy with
          | Some _ as p -> p
          | None -> Option.map (fun (_, _, policy) -> policy) preset
        in
        let approvals_reviewer =
          match requested_reviewer with
          | Some _ as r -> r
          | None -> Option.map (fun _ -> reviewer) preset
        in
        if approvals_reviewer = Some "auto_review"
           && not guardian_enabled then
          Select_rejected approve_for_me_unavailable
        else
          (match disabled resolved with
           | Some reason ->
               Select_rejected
                 (Printf.sprintf
                    "Permission profile `%s` is unavailable: %s." resolved
                    reason)
           | None ->
               let display_label =
                 match preset with
                 | None -> resolved
                 | Some ("auto", _, _) ->
                     if approvals_reviewer = Some "auto_review" then
                       "Approve for me"
                     else "Ask for approval"
                 | Some (_, label, _) -> label
               in
               let needs_confirmation =
                 match preset with
                 | Some ("full-access", _, _) -> true
                 | _ -> false
               in
               Select_ok
                 ( { selected_profile_id = resolved; approval_policy;
                     reviewer = approvals_reviewer; display_label },
                   needs_confirmation ))

(* Popup item order (open_permission_profiles_popup):
   Ask for approval, Approve for me (guardian only), Full
   Access, Read Only, then custom (non-':' ) profiles;
   empty catalog clears all; an active profile missing
   from the catalog is appended disabled-current. *)
let permission_popup_items ~guardian_enabled ~profiles ~active_profile_id =
  if profiles = [] then
    match active_profile_id with
    | Some id -> [ (id, true, Some "Not available on this server") ]
    | None -> []
  else
    let builtin =
      [ ("Ask for approval", active_profile_id = Some ":workspace", None) ]
      @ (if guardian_enabled then
           [ ("Approve for me", false, None) ]
         else [])
      @ [ ("Full Access",
           active_profile_id = Some ":danger-full-access", None);
          ("Read Only", active_profile_id = Some ":read-only", None) ]
    in
    let custom =
      profiles
      |> List.filter (fun p -> not (starts_with p.profile_id ":"))
      |> List.map (fun p ->
             ( p.profile_id, active_profile_id = Some p.profile_id,
               if p.allowed then None else Some "disabled" ))
    in
    let items = builtin @ custom in
    match active_profile_id with
    | Some id
      when (not (List.exists (fun p -> p.profile_id = id) profiles))
           && not (List.exists (fun (_, current, _) -> current) items) ->
        items @ [ (id, true, Some "Not available on this server") ]
    | _ -> items

(* preset_matches_current, reduced to the observed
   predicates: approval must match; full-access = Disabled
   profile; read-only = managed, no writable roots, same
   network; auto = managed, cwd writable, not full-disk. *)
type profile_shape = {
  managed : bool;
  disabled : bool;
  writable_roots_empty : bool;
  cwd_writable : bool;
  full_disk_write : bool;
  network_matches_preset : bool;
}

let preset_matches_current ~current_approval ~preset_approval ~preset_id
    shape =
  if current_approval <> preset_approval then false
  else
    match preset_id with
    | "full-access" -> shape.disabled
    | "read-only" ->
        shape.managed && (not shape.full_disk_write)
        && shape.writable_roots_empty && shape.network_matches_preset
    | "auto" ->
        shape.managed && shape.cwd_writable
        && not shape.full_disk_write
    | _ -> false

(* Disabled preset rows: shown with (disabled) + reason,
   navigation and numeric shortcuts skip them. *)
let next_enabled_index rows current =
  let n = List.length rows in
  let rec go step =
    if step > n then current
    else
      let idx = (current + step) mod n in
      if List.nth rows idx then idx else go (step + 1)
  in
  if n = 0 then current else go 1

let shortcut_selects rows idx =
  idx >= 0 && idx < List.length rows && List.nth rows idx

(* ---- local workspace permissions / diff / PR lookup ---- *)

type workspace_context = {
  is_local_daemon : bool;
  has_default_environment : bool;
  thread_settings_confirmed : bool;
  read_only_history : bool;
  environment_is_server_local : bool;
  cwd_is_only_root : bool;
  environment_cwd_is_session_cwd : bool;
  has_thread : bool;
  session_roots_are_session_cwd_only : bool;
  session_flags_permission_keys : bool;
  active_profile_id : string option;
  profile_disabled : bool;
  config_server_applied : bool;
  application_network_enabled : bool;
}

let local_workspace_permissions ctx =
  if not ctx.is_local_daemon then false
  else
    let matches =
      if ctx.has_default_environment then
        ctx.thread_settings_confirmed
        && (not ctx.read_only_history)
        && ctx.environment_is_server_local && ctx.cwd_is_only_root
        && ctx.environment_cwd_is_session_cwd
      else
        (not ctx.has_thread) && ctx.session_roots_are_session_cwd_only
    in
    matches && not ctx.session_flags_permission_keys

let diff_permission_profile ctx =
  if local_workspace_permissions ctx then ctx.active_profile_id else None

type pull_request_lookup =
  | Lookup_daemon_default
  | Lookup_profile of string
  | Lookup_skip

let pull_request_lookup ctx =
  if not (local_workspace_permissions ctx) then Lookup_daemon_default
  else if (not ctx.config_server_applied)
          || ctx.application_network_enabled then Lookup_skip
  else
    match ctx.active_profile_id with
    | Some id -> Lookup_profile id
    | None ->
        if ctx.profile_disabled then
          Lookup_profile ":danger-full-access"
        else Lookup_daemon_default

(* History cell: emitted on selection change, on selecting
   the current preset, and for full access only after
   confirmation. *)
let permissions_history_cell ~label ~confirmed =
  if confirmed then Some ("Permissions updated to " ^ label) else None
