(* Chat composer configuration, slash-catalog feature
   gating, history response routing and vim bridges.
   Upstream: bottom_pane/chat_composer.rs lines 562-1550
   (51 residual declarations) at 52baeae.  Host effects
   (popup sync, file search restart, frame scheduling)
   are recorded in an ordered effect list.
   ococ overlap: lib/permission.ml hybrid gate, mini
   composer; catalog gating is codex. *)

(* Commands a parent-owned (spawned child) thread may run
   with arguments, and the wider bare-command allowlist.
   Names are slash command names (MultiAgents =
   "subagents", ElevateSandbox = "setup-default-sandbox"),
   not variant names. *)
let parent_owned_command_is_allowed command args =
  if List.mem command [ "export"; "title"; "statusline"; "rc" ] then true
  else
    args = ""
    && List.mem command
         [ "feedback"; "new"; "clear"; "resume"; "app"; "side";
           "btw"; "agents"; "subagents"; "vim"; "keymap";
           "config"; "setup-default-sandbox"; "experimental"; "memories";
           "quit"; "exit"; "logout"; "copy"; "raw"; "diff";
           "mention"; "skills"; "import"; "hooks"; "status";
           "warnings"; "daemon"; "usage"; "ide"; "debug-config";
           "theme"; "pets"; "ps"; "stop"; "memory-drop";
           "memory-update"; "mcp"; "apps"; "plugins"; "rollout" ]

type pending_paste_handling = Expand | Preserve

type mention_completion_target = {
  range : int * int;
  query : string;
  prebuilt_mentions : string list option;
}

type shell_prefix_handling = Interpret | Literal

type composer_draft_snapshot = {
  vim_normal_mode : bool;
  text : string;
  command_prefix :
    Codex_composer_draft_attachments.command_prefix_handling option;
  cursor : int;
  local_image_paths : string list;
  remote_image_urls : string list;
  pending_pastes : (string * string) list;
  startup_local_history : string list;
}

type chat_composer_config = {
  popups_enabled : bool;
  slash_commands_enabled : bool;
  shell_commands_enabled : bool;
  mutable image_paste_enabled : bool;
  blockquote_paste_enabled : bool;
  trim_submission : bool;
  reset_vim_on_submission : bool;
  undo_enabled : bool;
}

let config_default () =
  { popups_enabled = true; slash_commands_enabled = true;
    shell_commands_enabled = true; image_paste_enabled = true;
    blockquote_paste_enabled = true; trim_submission = true;
    reset_vim_on_submission = true; undo_enabled = true }

(* Text answers: markdown, no popups/commands/images. *)
let config_plain_text () =
  { popups_enabled = false; slash_commands_enabled = false;
    shell_commands_enabled = false; image_paste_enabled = false;
    blockquote_paste_enabled = true; trim_submission = true;
    reset_vim_on_submission = true; undo_enabled = false }

type effect =
  | Sync_popups
  | Refresh_mention_candidates
  | Restart_file_search of string
  | Schedule_frame
  | Set_history_at_mention_restore of bool

type composer = {
  config : chat_composer_config;
  mutable has_focus : bool;
  mutable enhanced_keys_supported : bool;
  mutable placeholder_text : string;
  mutable disable_paste_burst : bool;
  mutable frame_requester : int option;
  mutable effort_tier : string option;
  mutable effort_observed : bool;
  mutable effort_ignition : string option;
  mutable effort_transition : bool;
  mutable skills : string list option;
  mutable cloud_account_skills : string list;
  mutable plugins : string list option;
  mutable task_mentions : string list option;
  mutable connectors_snapshot : string option;
  mutable collaboration_modes_enabled : bool;
  mutable connectors_enabled : bool;
  mutable plugins_command_enabled : bool;
  mutable token_activity_command_enabled : bool;
  mutable service_tier_commands_enabled : bool;
  mutable service_tier_commands : string list;
  mutable model_speeds : (string * float) list;
  mutable model_command_description : string option;
  mutable mentions_v2_enabled : bool;
  mutable goal_command_enabled : bool;
  mutable pets_command_enabled : bool;
  mutable voice_command_enabled : bool;
  mutable worktrees_enabled : bool;
  mutable windows_degraded_sandbox_active : bool;
  mutable side_conversation_active : bool;
  mutable collaboration_mode_indicator : string option;
  mutable goal_status_indicator : string option;
  mutable ide_context_active : bool;
  mutable refresh_cloud_plugins : bool;
  mutable active_popup_kind : string;
  mutable current_file_query : string option;
  mutable mention_bindings :
    (int * Codex_composer_draft_attachments.composer_mention_binding)
    list;
  mutable app_event_sender : int;
  mutable keymap_id : int;
  mutable footer_hints : (string * string option) list;
  mutable vim_enabled : bool;
  mutable vim_normal_mode : bool;
  mutable vim_search_enabled : bool;
  mutable edit_history_cleared : bool;
  mutable footer_mode : string;
  mutable draft_text : string;
  mutable is_bash_mode : bool;
  mutable pending_pastes : (string * string) list;
  mutable text_revision : int;
  mutable history_metadata : (string * int * int) option;
  mutable startup_local_history : string list;
  mutable local_history : string list;
  mutable effects : effect list;
}

let record composer effect = composer.effects <- composer.effects @ [ effect ]
let take_effects composer =
  let effects = composer.effects in
  composer.effects <- [];
  effects

let new_with_config ~has_input_focus ~enhanced_keys_supported
    ~placeholder_text ~disable_paste_burst config =
  { config; has_focus = has_input_focus; enhanced_keys_supported;
    placeholder_text; disable_paste_burst; frame_requester = None;
    effort_tier = None; effort_observed = false;
    effort_ignition = None; effort_transition = false;
    skills = None; cloud_account_skills = []; plugins = None;
    task_mentions = None; connectors_snapshot = None;
    collaboration_modes_enabled = false; connectors_enabled = false;
    plugins_command_enabled = false;
    token_activity_command_enabled = false;
    service_tier_commands_enabled = false; service_tier_commands = [];
    model_speeds = []; model_command_description = None;
    mentions_v2_enabled = false; goal_command_enabled = false;
    pets_command_enabled = false; voice_command_enabled = false;
    worktrees_enabled = false;
    windows_degraded_sandbox_active = false;
    side_conversation_active = false;
    collaboration_mode_indicator = None;
    goal_status_indicator = None; ide_context_active = false;
    refresh_cloud_plugins = false; active_popup_kind = "none";
    current_file_query = None; mention_bindings = [];
    app_event_sender = 0; keymap_id = 0; footer_hints = [];
    vim_enabled = false; vim_normal_mode = false;
    vim_search_enabled = false; edit_history_cleared = false;
    footer_mode = "empty"; draft_text = ""; is_bash_mode = false;
    pending_pastes = []; text_revision = 0; history_metadata = None;
    startup_local_history = []; local_history = []; effects = [] }

let set_frame_requester composer requester =
  composer.frame_requester <- Some requester

(* Genuine Max/Ultra change after the baseline queues the
   ignition + status transition and schedules a frame. *)
let set_active_reasoning_effort composer effort ~animations_enabled
    ~has_previous_status =
  let tier = effort in
  let is_baseline = not composer.effort_observed in
  composer.effort_observed <- true;
  if composer.effort_tier = tier then false
  else begin
    composer.effort_tier <- tier;
    composer.effort_ignition <- None;
    composer.effort_transition <- false;
    (match tier with
     | Some tier
       when (not is_baseline) && animations_enabled
            && (tier = "max" || tier = "ultra") ->
         composer.effort_ignition <- Some tier;
         if has_previous_status then composer.effort_transition <- true;
         if composer.frame_requester <> None then
           record composer Schedule_frame
     | _ -> ());
    true
  end

let set_active_reasoning_effort_baseline composer effort =
  composer.effort_tier <- effort;
  composer.effort_observed <- true;
  composer.effort_ignition <- None;
  composer.effort_transition <- false

let refresh_mentions_v2_popup_candidates composer =
  if composer.active_popup_kind = "mention_v2" then
    record composer Refresh_mention_candidates

let set_skill_mentions composer skills =
  composer.skills <- skills;
  refresh_mentions_v2_popup_candidates composer;
  record composer Sync_popups

let set_cloud_plugin_refresh composer enabled =
  composer.refresh_cloud_plugins <- enabled

let set_plugin_mentions composer plugins =
  composer.plugins <- plugins;
  refresh_mentions_v2_popup_candidates composer;
  record composer Sync_popups

let restart_open_search composer =
  if
    List.mem composer.active_popup_kind [ "file"; "mention_v2" ]
  then
    match composer.current_file_query with
    | Some query -> record composer (Restart_file_search query)
    | None -> ()

let update_slash_command_catalog composer update =
  update composer;
  record composer Sync_popups

let set_plugins_command_enabled composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.plugins_command_enabled <- enabled)

let set_mentions_v2_enabled composer enabled =
  composer.mentions_v2_enabled <- enabled;
  record composer (Set_history_at_mention_restore enabled);
  record composer Sync_popups

let set_image_paste_enabled composer enabled =
  composer.config.image_paste_enabled <- enabled

let set_connector_mentions composer snapshot =
  composer.connectors_snapshot <- snapshot;
  record composer Sync_popups

(* Ordered by current mention elements; bindings that no
   longer match sigil/mention are dropped, all cleared. *)
let take_mention_bindings composer elements =
  let ordered =
    List.filter_map
      (fun (id, sigil, mention) ->
        match List.assoc_opt id composer.mention_bindings with
        | Some binding
          when binding.sigil = sigil && binding.mention = mention ->
            Some binding
        | _ -> None)
      elements
  in
  composer.mention_bindings <- [];
  ordered

let set_collaboration_modes_enabled composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.collaboration_modes_enabled <- enabled)

let set_connectors_enabled composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.connectors_enabled <- enabled)

let set_service_tier_commands_enabled composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.service_tier_commands_enabled <- enabled)

let set_model_commands composer description commands speeds =
  update_slash_command_catalog composer (fun c ->
      c.model_command_description <- description;
      c.service_tier_commands <- commands;
      c.model_speeds <- speeds)

let set_voice_command_enabled composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.voice_command_enabled <- enabled)

let set_app_event_sender composer sender =
  composer.app_event_sender <- sender

let set_collaboration_mode_indicator composer indicator =
  composer.collaboration_mode_indicator <- indicator

let set_goal_status_indicator composer indicator =
  composer.goal_status_indicator <- indicator

let set_ide_context_active composer active =
  composer.ide_context_active <- active

let set_side_conversation_active composer active =
  update_slash_command_catalog composer (fun c ->
      c.side_conversation_active <- active)

(* Compatibility shim: steer mode was removed. *)
let set_steer_enabled _composer _enabled = ()

let set_windows_degraded_sandbox_active composer enabled =
  update_slash_command_catalog composer (fun c ->
      c.windows_degraded_sandbox_active <- enabled)

let set_history_metadata composer thread_id log_id entry_count =
  composer.history_metadata <- Some (thread_id, log_id, entry_count)

type history_entry_response =
  | Found of string
  | Search of string
  | Ignored

let on_history_entry_response composer response ~apply_entry
    ~apply_search =
  match response with
  | Found entry ->
      apply_entry entry;
      ignore composer;
      true
  | Search result ->
      apply_search result;
      true
  | Ignored -> false

let apply_history_batch_result _composer result ~apply_search =
  match result with
  | None -> false
  | Some result ->
      apply_search result;
      true

let on_history_batch_response composer result ~apply_search =
  apply_history_batch_result composer result ~apply_search

let on_history_batch_error composer result ~apply_search =
  apply_history_batch_result composer result ~apply_search

let record_local_user_message_history composer entry =
  composer.local_history <- composer.local_history @ [ entry ]

let record_replayed_user_message_history composer entry =
  composer.local_history <- composer.local_history @ [ entry ]

let restore_startup_local_history composer history =
  composer.startup_local_history <- history;
  List.iter (record_local_user_message_history composer) history

(* Vim toggle flushes burst (caller), resets footer mode,
   and discards edit history when undo is disabled. *)
let set_vim_enabled composer enabled ~flush_burst =
  flush_burst ();
  composer.vim_search_enabled <- true;
  composer.vim_enabled <- enabled;
  composer.vim_normal_mode <- enabled;
  if not composer.config.undo_enabled then
    composer.edit_history_cleared <- true;
  composer.footer_mode <- "empty"

let enable_vim_in_insert_mode composer ~flush_burst =
  set_vim_enabled composer true ~flush_burst;
  composer.vim_normal_mode <- false

let resume_text_entry composer = composer.vim_normal_mode <- false

let toggle_vim_enabled composer ~flush_burst =
  let enabled = not composer.vim_enabled in
  set_vim_enabled composer enabled ~flush_burst;
  enabled

let is_vim_enabled composer = composer.vim_enabled

let parse_slash_name text =
  let lead =
    Codex_composer_draft_attachments.trim_start_len text
  in
  if lead < String.length text && text.[lead] = '/' then
    let rest =
      String.sub text (lead + 1) (String.length text - lead - 1)
    in
    let name =
      match String.index_opt rest ' ' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    Some name
  else None

let is_agent_command composer =
  (not composer.is_bash_mode)
  &&
  match parse_slash_name composer.draft_text with
  | Some ("agents" | "subagents") -> true
  | _ -> false

let can_show_interrupt_hint composer ~key_is_esc =
  not (key_is_esc && is_agent_command composer)

let vim_mode_indicator_span composer =
  if not composer.vim_enabled then None
  else
    Some
      (if composer.vim_normal_mode then ("NORMAL", "magenta")
       else ("INSERT", "green"))

let right_footer_line_with_context composer ~context_line =
  let parts =
    List.filter_map Fun.id
      [ context_line;
        Option.map fst (vim_mode_indicator_span composer) ]
  in
  String.concat " | " parts

let text_revision composer = composer.text_revision

(* Expand pending paste placeholders in place. *)
let current_text_with_pending composer =
  List.fold_left
    (fun text (placeholder, pasted) ->
      let n = String.length text and m = String.length placeholder in
      let rec go i acc =
        if i + m > n then acc ^ String.sub text i (n - i)
        else if String.sub text i m = placeholder then
          go (i + m) (acc ^ pasted)
        else go (i + 1) (acc ^ String.make 1 text.[i])
      in
      go 0 "")
    composer.draft_text composer.pending_pastes
