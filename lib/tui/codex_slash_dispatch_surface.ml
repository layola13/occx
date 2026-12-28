(* Slash command dispatch: sources, prepared args, archive
   confirmation, service-tier dispatch, workspace permission
   gating, plan/side requests, active-task blocking, the
   bare and inline-args dispatch tables, queued prompt
   submission and drain policy, side/review guards.
   Upstream: chatwidget/slash_dispatch.rs non-test residual
   body (31 declarations) at 52baeae.  Commands are
   descriptors carrying the upstream predicate answers;
   widget side effects are ordered effect strings plus
   explicit state fields.  Guard order and wording follow
   upstream.
   ococ overlap: tui_message slash parsing shape; dispatch
   policy and copy are codex. *)

type slash_command_dispatch_source =
  | Source_live
  | Source_queued
  | Source_queued_persistent

type prepared_slash_command_args = {
  prepared_args : string;
  prepared_text_elements : (int * int) list;
  prepared_pending_pastes : (string * string) list;
  prepared_local_images : string list;
  prepared_remote_image_urls : string list;
  prepared_mention_bindings : string list;
  prepared_source : slash_command_dispatch_source;
}

let side_starting_context_label = "Side starting..."

let side_slash_command_unavailable_hint =
  "Press Ctrl+C to return to the main thread first."

let goal_usage_hint = "Example: /goal improve benchmark coverage"
let raw_usage = "Usage: /raw [on|off]"

let usage_chatgpt_login_required =
  "Sign in with ChatGPT to use /usage."

let goal_prefix = "/goal "

type goal_control_command =
  | Goal_clear
  | Goal_set_status of [ `Paused | `Active ]

(* Command descriptor: name plus upstream predicate answers
   (switches_session, queues_during_task,
   available_during_task, requires_dispatch_validation,
   supports_inline_args, available_in_side_conversation). *)
type slash_command = {
  command_name : string;
  switches_session : bool;
  queues_during_task : bool;
  available_during_task : bool;
  requires_dispatch_validation : bool;
  supports_inline_args : bool;
  available_in_side_conversation : bool;
}

let command name =
  { command_name = name; switches_session = false;
    queues_during_task = false; available_during_task = false;
    requires_dispatch_validation = false;
    supports_inline_args = false;
    available_in_side_conversation = false }

type dispatch_state = {
  mutable active_side_conversation : bool;
  mutable thread_id : string option;
  mutable is_task_running : bool;
  mutable turn_running_or_admitted : bool;
  mutable agent_turn_running : bool;
  mutable is_review_mode : bool;
  mutable read_only_history : bool;
  mutable ephemeral : bool;
  mutable has_pending_submission : bool;
  mutable pending_image_submission : bool;
  mutable blocks_direct_input : bool;
  mutable persistent_turn : bool;
  mutable user_turn_pending_or_running : bool;
  mutable composer_local_images : string list;
  mutable remote_image_urls : string list;
  mutable has_queued_follow_up : bool;
  mutable mcp_startup_pending : bool;
  mutable user_turn_pending_start : bool;
  mutable suppress_queue_autosend : bool;
  mutable composer_text : string;
  mutable composer_vim_enabled : bool;
  mutable pets_enabled : bool;
  mutable daybreak_feature_enabled : bool;
  mutable daybreak_enabled : bool;
  mutable goals_feature_enabled : bool;
  mutable plugins_feature_enabled : bool;
  mutable persistent_mode_available : bool;
  mutable session_configured : bool;
  mutable permission_popup_pending : bool;
  mutable wait_for_picker : bool;
  mutable recovered_queue : bool;
  mutable modal_or_popup_active : bool;
  mutable active_view_is_status : bool;
  mutable usage_command_available : bool;
  mutable member_usage_hidden : bool;
  mutable requires_openai_auth : bool;
  mutable quota_source_is_account : bool;
  mutable effects : string list;
}

let emit state effect = state.effects <- state.effects @ [ effect ]
let add_error state message = emit state ("error:" ^ message)

let add_info state message hint =
  emit state
    ("info:" ^ message
     ^ (match hint with Some h -> "|" ^ h | None -> ""))

(* ---- archive confirmation ---- *)

type selection_item = {
  item_name : string;
  item_description : string option;
  item_dismiss_on_select : bool;
  item_action : string option;
}

type selection_view = {
  view_title : string option;
  view_subtitle : string option;
  view_id : string option;
  require_full_confirmation : bool;
  view_items : selection_item list;
}

let session_confirmation_view_id = "session_confirmation"

let show_archive_confirmation state side_thread_id warning =
  let view =
    { view_title = Some "Archive this session?";
      view_subtitle = Some warning;
      view_id = Some session_confirmation_view_id;
      require_full_confirmation = true;
      view_items =
        [ { item_name = "No, don't archive";
            item_description =
              Some "Return to the current session";
            item_dismiss_on_select = true; item_action = None };
          { item_name = "Yes, archive";
            item_description = Some "Archive this session now";
            item_dismiss_on_select = true;
            item_action =
              Some
                (match side_thread_id with
                 | Some thread_id ->
                     "archive_side_thread:" ^ thread_id
                 | None -> "archive_current_thread") } ] }
  in
  emit state ("show_selection_view:" ^ Option.value view.view_title ~default:"");
  emit state "request_redraw";
  view

(* ---- service tier ---- *)

let handle_service_tier_command_dispatch state command_name =
  if state.active_side_conversation then begin
    add_error state
      (Printf.sprintf
         "'/%s' is unavailable in side conversations. %s"
         command_name side_slash_command_unavailable_hint);
    emit state "drain_pending_submission_state";
    emit state "record_pending_slash_command_history"
  end
  else begin
    emit state ("record_command:" ^ command_name);
    emit state ("toggle_service_tier:" ^ command_name);
    emit state "record_pending_slash_command_history"
  end

(* ---- local workspace permissions ---- *)

type workspace_permissions_input = {
  remote_is_local_daemon : bool option;
  default_environment : [ `Only of bool * bool * bool * bool
                        | `None ] option;
  (* Only (confirmed, read_only, server_local, cwd_is_only_root
     && path matches) *)
  thread_id_present : bool;
  workspace_roots_match_cwd : bool;
  session_flags_override_permissions : bool;
  active_profile_id : string option;
}

let local_workspace_permissions input =
  match input.remote_is_local_daemon with
  | None | Some false -> None
  | Some true ->
      let matches_workspace =
        match input.default_environment with
        | Some (`Only (confirmed, read_only, server_local, path_ok)) ->
            (* History and inferred sessions can borrow another
               thread's settings. *)
            confirmed && not read_only && server_local && path_ok
        | Some `None | None ->
            (* Before thread creation, the TUI only has the
               startup workspace. *)
            (not input.thread_id_present)
            && input.workspace_roots_match_cwd
      in
      (* command/exec can reload a profile by ID, but cannot
         replay the permission definitions that thread/start
         received from CLI flags. *)
      if (not matches_workspace)
         || input.session_flags_override_permissions
      then None
      else Some input.active_profile_id

let diff_permission_profile input =
  match local_workspace_permissions input with
  | None -> None
  | Some profile_id -> profile_id

(* ---- plan / side ---- *)

let apply_plan_slash_command state ~collaboration_modes_enabled
    ~plan_mask_available =
  if not collaboration_modes_enabled then begin
    add_info state "Collaboration modes are disabled."
      (Some "Enable collaboration modes to use /plan.");
    false
  end
  else if plan_mask_available then begin
    emit state "set_collaboration_mask:plan";
    true
  end
  else begin
    add_info state "Plan mode unavailable right now." None;
    false
  end

let request_side_conversation state parent_thread_id user_message =
  emit state ("side_context_label:" ^ side_starting_context_label);
  emit state "request_redraw";
  emit state
    (Printf.sprintf "start_side:%s:%s" parent_thread_id
       (if user_message <> None then "new" else "reuse"))

let request_empty_side_conversation state cmd =
  match state.thread_id with
  | None ->
      add_error state
        (Printf.sprintf
           "'/%s' is unavailable before the session starts."
           cmd.command_name)
  | Some parent -> request_side_conversation state parent None

let emit_raw_output_mode_changed state enabled =
  emit state
    ("raw_output_mode_changed:" ^ string_of_bool enabled)

(* ---- active-task blocking ---- *)

let slash_command_blocked_by_active_task state cmd source =
  if cmd.switches_session then begin
    (* Only a started turn stays subscribed when navigating
       away. *)
    let busy =
      state.turn_running_or_admitted || state.is_review_mode
    in
    let resumable =
      state.agent_turn_running && state.thread_id <> None
      && not state.ephemeral
    in
    state.has_pending_submission
    || state.pending_image_submission
    || (busy && not state.read_only_history && not resumable)
  end
  else if source = Source_live && cmd.queues_during_task then begin
    if state.blocks_direct_input || state.persistent_turn then
      true
    else if cmd.command_name = "review" then
      if state.user_turn_pending_or_running then
        (* Review instructions have no image field.  Keep the
           draft intact. *)
        state.composer_local_images <> []
        || state.remote_image_urls <> []
      else state.has_queued_follow_up
    else false
  end
  else
    ((not cmd.available_during_task)
     && (state.agent_turn_running || state.is_review_mode
         || (state.is_task_running
             && (state.mcp_startup_pending
                 || state.user_turn_pending_start))))
    || (cmd.command_name = "cd" && state.user_turn_pending_start)
    || (cmd.command_name = "export"
        && state.suppress_queue_autosend)

(* ---- guards ---- *)

let ensure_slash_command_allowed_in_side_conversation state cmd =
  if (not state.active_side_conversation)
     || cmd.available_in_side_conversation
  then true
  else begin
    add_error state
      (Printf.sprintf
         "'/%s' is unavailable in side conversations. %s"
         cmd.command_name side_slash_command_unavailable_hint);
    if (not cmd.requires_dispatch_validation)
       && cmd.command_name <> "persistent"
       && cmd.command_name <> "goal"
    then emit state "drain_pending_submission_state";
    false
  end

let ensure_side_command_allowed_outside_review state cmd =
  if (cmd.command_name <> "side" && cmd.command_name <> "btw")
     || not state.is_review_mode
  then true
  else begin
    add_error state
      (Printf.sprintf
         "'/%s' is unavailable while code review is running."
         cmd.command_name);
    emit state "drain_pending_submission_state";
    false
  end

let ensure_usage_command_available state =
  if state.usage_command_available then true
  else begin
    let message =
      if state.member_usage_hidden then
        "Usage analytics are unavailable."
      else if state.requires_openai_auth
              && state.quota_source_is_account
      then usage_chatgpt_login_required
      else
        "/usage is unavailable for this provider. Use /status \
         to check usage."
    in
    add_error state message;
    false
  end

(* ---- bare dispatch ---- *)

(* Host facts needed by individual arms. *)
type dispatch_host = {
  selected_model : string;
  model_requires_daybreak : bool;
  daybreak_account_eligible : bool;
  daybreak_availability : bool option;
  collaboration_modes_enabled : bool;
  plan_mask_available : bool;
  session_cwd : string;
  rollout_path : string option;
  rate_limit_source_present : bool;
  thread_params_cloud : bool;
  init_prompt : string;
  goal_usage : string;
  parent_owned_input_message : string;
  compaction_header : string;
  compaction_details : string;
}

let dispatch_command_from_source state host cmd source =
  if cmd.command_name = "pets" && not state.pets_enabled then ()
  else if
    not (ensure_slash_command_allowed_in_side_conversation state cmd)
  then ()
  else if not (ensure_side_command_allowed_outside_review state cmd)
  then ()
  else if
    (* The full-screen picker stops polling for approvals.
       Named resumes skip it. *)
    slash_command_blocked_by_active_task state cmd source
    || (cmd.command_name = "resume" && state.agent_turn_running)
  then begin
    emit state
      ("error_event:'/" ^ cmd.command_name
       ^ "' is disabled while a task is in progress.");
    (* Retain attachments when the composer has deferred
       consuming the draft. *)
    if state.composer_text = "" then
      emit state "drain_pending_submission_state";
    emit state "request_redraw"
  end
  else begin
    let queued =
      if source = Source_live && cmd.requires_dispatch_validation
      then begin
        emit state "set_composer_text:";
        if cmd.switches_session || cmd.command_name = "review"
        then emit state "drain_pending_submission_state";
        if state.composer_vim_enabled then
          emit state "enable_vim_in_insert_mode";
        if cmd.queues_during_task
           && state.user_turn_pending_or_running
        then begin
          emit state ("queue_user_message:/" ^ cmd.command_name);
          true
        end
        else false
      end
      else false
    in
    if not queued then begin
      (* Bare /cd delegates to the inline argument
         dispatcher. *)
      if cmd.command_name <> "cd" then
        emit state ("record_command:" ^ cmd.command_name);
      match cmd.command_name with
      | "daybreak" ->
          if not state.daybreak_feature_enabled then ()
          else if host.model_requires_daybreak then
            add_info state
              (Printf.sprintf
                 "%s requires Daybreak. Use /model to choose a \
                  model with Standard access."
                 host.selected_model)
              None
          else if
            (not state.daybreak_enabled)
            && not host.daybreak_account_eligible
          then
            add_error state
              "Daybreak requires the OpenAI provider with either \
               ChatGPT sign-in or an API key with Daybreak \
               support enabled."
          else if
            (not state.daybreak_enabled)
            && host.daybreak_availability <> Some true
          then
            if host.daybreak_availability = Some false then
              add_info state
                "Daybreak is not available for this account. \
                 Apply at \
                 https://openai.com/form/enterprise-trusted-access-for-cyber/. \
                 Learn more at \
                 https://help.openai.com/en/articles/20001326."
                None
            else
              add_error state
                "Daybreak availability could not be determined \
                 from the connected host's model catalog."
          else
            (match state.thread_id with
             | None ->
                 add_error state
                   "Daybreak is unavailable until the thread \
                    starts."
             | Some thread_id ->
                 emit state
                   (Printf.sprintf
                      "persist_daybreak_selection:%s:%s"
                      thread_id
                      (string_of_bool (not state.daybreak_enabled))))
      | "feedback" -> emit state "open_feedback"
      | "new" -> emit state "show_session_checkout_picker:new"
      | "archive" ->
          if state.active_side_conversation then
            (match state.thread_id with
             | Some target ->
                 emit state ("request_side_archive:" ^ target)
             | None -> ())
          else
            let warning =
              if state.is_task_running then
                "This will stop the current turn and archive the \
                 session."
              else
                "Are you sure? This will archive the current \
                 session"
            in
            ignore (show_archive_confirmation state None warning)
      | "logout" when not state.user_turn_pending_or_running ->
          emit state "logout"
      | "delete" | "logout" ->
          let logout = cmd.command_name = "logout" in
          let running = state.user_turn_pending_or_running in
          let title, warning, cancel, confirm, description =
            if logout then
              ( "Log out of Codex?",
                "This will exit Codex and may stop the current \
                 turn.",
                "No, stay signed in", "Yes, log out",
                "Sign out and exit Codex" )
            else
              ( "Delete this session?",
                (if running then
                   "Stops the current turn and deletes this \
                    session, subagents and saved side chats. \
                    Cannot be undone."
                 else
                   "Also deletes subagents and saved side chats. \
                    Cannot be undone."),
                "No, keep this session",
                "Yes, delete and return to command center",
                "Permanently delete this session now" )
          in
          emit state
            (Printf.sprintf "show_confirmation:%s|%s|%s|%s|%s"
               title warning cancel confirm description);
          state.wait_for_picker <- running;
          emit state "request_redraw"
      | "clear" -> emit state "clear_ui"
      | "resume" -> emit state "open_resume_picker"
      | "fork" -> emit state "show_session_checkout_picker:fork"
      | "worktree" -> emit state "show_managed_worktree_picker"
      | "app" -> (
          match state.thread_id with
          | None ->
              add_error state
                "Session is still starting; try /app again in a \
                 moment."
          | Some thread_id ->
              emit state ("open_desktop_thread:" ^ thread_id))
      | "init" -> emit state ("submit_user_message:" ^ host.init_prompt)
      | "compact" ->
          if state.blocks_direct_input then
            add_error state host.parent_owned_input_message
          else begin
            emit state "clear_token_usage";
            if not state.is_task_running then
              emit state "set_task_running:true";
            emit state "ensure_status_indicator";
            emit state
              ("set_status:" ^ host.compaction_header ^ "|"
               ^ host.compaction_details);
            state.user_turn_pending_start <- true;
            emit state "compact"
          end
      | "recap" -> (
          match state.thread_id with
          | None ->
              add_error state
                "Session is still starting; try /recap again in a \
                 moment."
          | Some thread_id ->
              emit state ("generate_recap:" ^ thread_id))
      | "review" ->
          emit state "open_review_popup";
          state.wait_for_picker <- true
      | "rename" ->
          emit state "counter:codex.thread.rename";
          emit state "show_rename_prompt"
      | "model" ->
          emit state "open_model_popup";
          emit state "defer_input_until_settings_applied"
      | "presets" -> emit state "open_quick_dial_menu"
      | "plan" ->
          ignore
            (apply_plan_slash_command state
               ~collaboration_modes_enabled:
                 host.collaboration_modes_enabled
               ~plan_mask_available:host.plan_mask_available)
      | "persistent" -> emit state "handle_persistent_command"
      | "goal"
        when source <> Source_queued
             && state.persistent_mode_available ->
          emit state "handle_persistent_command"
      | "goal" ->
          if not state.goals_feature_enabled then ()
          else
            (match state.thread_id with
             | Some thread_id ->
                 emit state ("open_thread_goal_menu:" ^ thread_id);
                 emit state "append_message_history:/goal"
             | None ->
                 add_info state host.goal_usage
                   (Some goal_usage_hint))
      | "voice" -> emit state "voice_control:toggle"
      | "side" | "btw" -> request_empty_side_conversation state cmd
      | "dot" -> emit state "dot_open:conversation"
      | "agents" -> emit state "open_agents_overview"
      | "multi-agents" -> emit state "open_agent_picker"
      | "permissions" ->
          (* Hold queued prompts while the app checks whether
             it can open the menu. *)
          state.suppress_queue_autosend <- true;
          state.permission_popup_pending <- true;
          emit state "open_permissions_popup"
      | "vim" -> emit state "toggle_vim_mode_and_notify"
      | "keymap" -> emit state "open_keymap_picker"
      | "elevate-sandbox" ->
          (* Windows-only upstream; unreachable elsewhere. *)
          emit state "elevate_sandbox_windows_only"
      | "experimental" -> emit state "open_experimental_popup"
      | "auto-review" ->
          emit state "open_auto_review_denials_popup"
      | "memories" -> emit state "open_memories_popup"
      | "quit" | "exit" ->
          emit state "request_quit_without_confirmation"
      | "copy" -> emit state "show_copy_picker"
      | "export" -> emit state "show_transcript_export_popup"
      | "raw" ->
          emit state "toggle_raw_output_mode_and_notify";
          emit_raw_output_mode_changed state true
      | "tui" -> emit state "show_tui_mode_picker"
      | "diff" -> emit state ("open_diff:" ^ host.session_cwd)
      | "mention" -> emit state "insert_str:@"
      | "skills" -> emit state "open_skills_menu"
      | "import" ->
          emit state "open_external_agent_config_migration"
      | "hooks" -> emit state "add_hooks_output"
      | "daemon" -> emit state "open_daemon_menu"
      | "rc" -> emit state "remote_control:menu"
      | "warnings" -> emit state "open_warnings"
      | "status" ->
          emit state "show_status";
          if host.rate_limit_source_present then
            emit state "refresh_rate_limits:status_command"
      | "cd" -> emit state "dispatch_command_with_args:cd:~"
      | "pwd" ->
          add_info state
            ("Current working directory: " ^ host.session_cwd)
            None
      | "usage" ->
          if ensure_usage_command_available state then
            emit state "open_usage_menu"
      | "ide" -> emit state "handle_ide_command"
      | "debug-config" -> emit state "add_debug_config_output"
      | "title" -> emit state "open_terminal_title_setup"
      | "statusline" -> emit state "open_status_line_setup"
      | "config" ->
          emit state "clear_config_panel_reasoning_summary";
          emit state "open_config_panel";
          emit state "refresh_config_reasoning_summary"
      | "theme" -> emit state "open_theme_picker"
      | "pets" -> emit state "open_pets_picker"
      | "ps" -> emit state "add_ps_output"
      | "stop" -> emit state "clean_background_terminals"
      | "memory-drop" | "memory-update" ->
          emit state "app_server_stub:Memory maintenance"
      | "mcp" -> emit state "add_mcp_output:tools_and_auth_only"
      | "apps" -> emit state "add_connectors_output"
      | "plugins" ->
          if host.thread_params_cloud
             && state.plugins_feature_enabled
          then begin
            emit state "open_cloud_plugins_popup";
            emit state "defer_input_until_settings_applied";
            emit state "refresh_plugin_mentions"
          end
          else emit state "add_plugins_output"
      | "rollout" -> (
          match host.rollout_path with
          | Some path ->
              add_info state ("Current rollout path: " ^ path) None
          | None ->
              add_info state "Rollout path is not available yet."
                None)
      | "test-approval" -> emit state "test_approval_request"
      | other -> emit state ("unhandled_command:" ^ other)
    end
  end

let dispatch_command state host cmd =
  dispatch_command_from_source state host cmd Source_live

(* ---- inline args ---- *)

let prepare_live_inline_args state ~prepare_inline_args_submission
    args text_elements =
  if state.composer_text = "" then Some (args, text_elements)
  else prepare_inline_args_submission ()

let clear_live_goal_submission state =
  emit state "set_composer_text:";
  emit state "set_composer_pending_pastes:";
  emit state "drain_pending_submission_state";
  if state.composer_vim_enabled then
    emit state "enable_vim_in_insert_mode"

type user_message = {
  message_text : string;
  message_local_images : string list;
  message_remote_image_urls : string list;
  message_text_elements : (int * int) list;
  message_mention_bindings : string list;
}

let prepared_inline_user_message state
    ~take_recent_submission_images ~take_remote_image_urls
    ~take_mention_bindings args text_elements local_images
    remote_image_urls mention_bindings source =
  let local_images, remote_image_urls, mention_bindings =
    if source = Source_live then
      ( take_recent_submission_images (),
        take_remote_image_urls (),
        take_mention_bindings () )
    else (local_images, remote_image_urls, mention_bindings)
  in
  ignore state;
  { message_text = args; message_local_images = local_images;
    message_remote_image_urls = remote_image_urls;
    message_text_elements = text_elements;
    message_mention_bindings = mention_bindings }

let lowercase = String.lowercase_ascii

let dispatch_prepared_command_with_args state host cmd prepared =
  let args = prepared.prepared_args in
  let trimmed = Codex_markdown_table_render.trim_whitespace args in
  if trimmed = "" then
    dispatch_command_from_source state host cmd
      prepared.prepared_source
  else begin
    emit state ("record_command:" ^ cmd.command_name);
    (match cmd.command_name with
     | "rc" ->
         add_error state
           "Open /rc and choose Disable to turn off remote \
            control."
     | "model" ->
         emit state ("handle_model_command_args:" ^ trimmed);
         emit state "settings_selection_closed"
     | "title" ->
         emit state ("handle_terminal_title_command_args:" ^ trimmed);
         emit state "settings_selection_closed"
     | "statusline" ->
         emit state ("handle_status_line_command_args:" ^ trimmed);
         emit state "settings_selection_closed"
     | "permissions" ->
         emit state ("select_permission_profile:" ^ trimmed)
     | "export" ->
         state.suppress_queue_autosend <- true;
         emit state
           (Printf.sprintf "export_transcript:%s:%s"
              (string_of_bool state.user_turn_pending_or_running)
              trimmed)
     | "cd" ->
         emit state ("request_working_directory_change:" ^ trimmed)
     | "pwd" -> add_error state "Usage: /pwd"
     | "usage" ->
         if ensure_usage_command_available state then
           (match lowercase trimmed with
            | "daily" | "weekly" | "cumulative" ->
                emit state ("open_analytics:" ^ lowercase trimmed)
            | _ ->
                if state.member_usage_hidden then
                  add_error state "Usage: /usage"
                else
                  add_error state
                    "Usage: /usage [daily|weekly|cumulative]")
     | "voice" -> (
         match lowercase trimmed with
         | "settings" -> emit state "open_realtime_settings"
         | "mute" -> emit state "voice_control:mute"
         | "stop" -> emit state "voice_control:stop"
         | _ ->
             add_error state "Usage: /voice [settings|mute|stop]")
     | "ide" -> emit state ("handle_ide_command_args:" ^ trimmed)
     | "mcp" ->
         if lowercase trimmed = "verbose" then
           emit state "add_mcp_output:full"
         else
           (match String.index_opt trimmed ' ' with
            | Some i
              when lowercase (String.sub trimmed 0 i) = "login"
                   && Codex_markdown_table_render.trim_whitespace
                        (String.sub trimmed (i + 1)
                           (String.length trimmed - i - 1))
                      <> "" ->
                let name =
                  Codex_markdown_table_render.trim_whitespace
                    (String.sub trimmed (i + 1)
                       (String.length trimmed - i - 1))
                in
                (match state.thread_id with
                 | Some thread_id ->
                     emit state
                       (Printf.sprintf "start_mcp_login:%s:%s" name
                          thread_id)
                 | None ->
                     add_error state
                       "MCP sign-in requires an active session.")
            | _ ->
                add_error state
                  "Usage: /mcp [verbose | login <name> \
                   [--environment <id>]]")
     | "keymap" -> (
         match lowercase trimmed with
         | "" -> emit state "open_keymap_picker"
         | "debug" -> emit state "open_keymap_debug"
         | _ -> add_error state "Usage: /keymap [debug]")
     | "raw" -> (
         match lowercase trimmed with
         | "on" ->
             emit state "set_raw_output_mode:true";
             emit_raw_output_mode_changed state true
         | "off" ->
             emit state "set_raw_output_mode:false";
             emit_raw_output_mode_changed state false
         | _ -> add_error state raw_usage)
     | "rename" ->
         emit state "counter:codex.thread.rename";
         let name = Codex_markdown_table_render.trim_whitespace args in
         if name = "" then
           add_error state "Thread name cannot be empty."
         else emit state ("set_thread_name:" ^ name)
     | "new" ->
         emit state ("show_session_checkout_picker:new:" ^ trimmed)
     | "clear" -> emit state ("clear_ui:" ^ trimmed)
     | "fork" ->
         emit state ("show_session_checkout_picker:fork:" ^ trimmed)
     | "plan" ->
         if
           apply_plan_slash_command state
             ~collaboration_modes_enabled:
               host.collaboration_modes_enabled
             ~plan_mask_available:host.plan_mask_available
         then begin
           emit state "clear_reasoning_buffer";
           emit state "set_status_header:Working";
           emit state ("submit_user_message:" ^ args)
         end
         else emit state ("restore_user_message:/plan " ^ args)
     | "goal" ->
         if not state.goals_feature_enabled then begin
           if prepared.prepared_source = Source_live then
             clear_live_goal_submission state
         end
         else
           let control =
             match lowercase trimmed with
             | "clear" -> Some Goal_clear
             | "edit" ->
                 emit state "open_thread_goal_editor";
                 if prepared.prepared_source = Source_live then
                   clear_live_goal_submission state;
                 None
             | "pause" -> Some (Goal_set_status `Paused)
             | "resume" -> Some (Goal_set_status `Active)
             | _ -> None
           in
           let handled_edit = lowercase trimmed = "edit" in
           if not handled_edit then
             (match control with
              | Some command -> (
                  match state.thread_id with
                  | None ->
                      add_info state host.goal_usage
                        (Some
                           "The session must start before you can \
                            change a goal.");
                      if prepared.prepared_source = Source_live then
                        clear_live_goal_submission state
                  | Some thread_id ->
                      (match command with
                       | Goal_clear ->
                           emit state
                             ("clear_thread_goal:" ^ thread_id)
                       | Goal_set_status status ->
                           emit state
                             (Printf.sprintf
                                "set_thread_goal_status:%s:%s"
                                thread_id
                                (match status with
                                 | `Paused -> "paused"
                                 | `Active -> "active")));
                      emit state
                        ("append_message_history:/goal " ^ trimmed);
                      if prepared.prepared_source = Source_live then
                        clear_live_goal_submission state)
              | None -> (
                  match state.thread_id with
                  | None ->
                      if prepared.prepared_source = Source_live
                      then begin
                        emit state
                          ("queue_user_message:" ^ goal_prefix
                           ^ args);
                        clear_live_goal_submission state
                      end
                      else
                        add_info state host.goal_usage
                          (Some
                             "The session must start before you \
                              can set a goal.")
                  | Some thread_id ->
                      emit state
                        (Printf.sprintf "set_thread_goal_draft:%s:%s"
                           thread_id args);
                      emit state
                        ("append_message_history:/goal " ^ args);
                      if prepared.prepared_source = Source_live then
                        clear_live_goal_submission state))
     | "side" | "btw" -> (
         match state.thread_id with
         | None ->
             add_error state
               (Printf.sprintf
                  "'/%s' is unavailable before the session starts."
                  cmd.command_name)
         | Some parent ->
             request_side_conversation state parent (Some args))
     | "review" -> emit state ("submit_review_custom:" ^ args)
     | "resume" -> emit state ("resume_session_by_id_or_name:" ^ args)
     | "pets"
       when List.mem (lowercase trimmed)
              [ "disable"; "disabled"; "hide"; "hidden"; "off";
                "none" ] ->
         emit state "pet_disabled"
     | "pets" -> emit state ("select_pet_by_id:" ^ args)
     | _ ->
         dispatch_command_from_source state host cmd
           prepared.prepared_source);
    if prepared.prepared_source = Source_live
       && cmd.command_name <> "goal"
    then emit state "drain_pending_submission_state"
  end

let dispatch_command_with_args state host
    ~prepare_inline_args_submission cmd args text_elements =
  if cmd.command_name = "pets" && not state.pets_enabled then ()
  else if
    not (ensure_slash_command_allowed_in_side_conversation state cmd)
  then ()
  else if not (ensure_side_command_allowed_outside_review state cmd)
  then ()
  else if not cmd.supports_inline_args then
    dispatch_command state host cmd
  else if slash_command_blocked_by_active_task state cmd Source_live
  then begin
    emit state
      ("error_event:'/" ^ cmd.command_name
       ^ "' is disabled while a task is in progress.");
    emit state "request_redraw"
  end
  else if Codex_markdown_table_render.trim_whitespace args = "" then dispatch_command state host cmd
  else if cmd.command_name = "goal" then
    dispatch_prepared_command_with_args state host cmd
      { prepared_args = args;
        prepared_text_elements = text_elements;
        prepared_pending_pastes = [];
        prepared_local_images = state.composer_local_images;
        prepared_remote_image_urls = state.remote_image_urls;
        prepared_mention_bindings = [];
        prepared_source = Source_live }
  else
    match
      prepare_live_inline_args state ~prepare_inline_args_submission
        args text_elements
    with
    | None -> ()
    | Some (prepared_args, prepared_elements) ->
        if
          (cmd.queues_during_task
           && state.user_turn_pending_or_running)
          || (cmd.command_name = "plan"
              && not state.session_configured)
        then
          emit state
            ("queue_user_message:/" ^ cmd.command_name ^ " "
             ^ prepared_args)
        else
          dispatch_prepared_command_with_args state host cmd
            { prepared_args;
              prepared_text_elements = prepared_elements;
              prepared_pending_pastes = [];
              prepared_local_images = [];
              prepared_remote_image_urls = [];
              prepared_mention_bindings = [];
              prepared_source = Source_live }

(* ---- queued prompts ---- *)

type queue_drain = Drain_continue | Drain_stop

let queued_command_drain_result state cmd
    ~can_change_working_directory ~managed_worktree_available =
  (* A rejected /plan must keep the next prompt paused even
     after a picker closes. *)
  if cmd.command_name = "plan"
     && not state.user_turn_pending_or_running
  then
    state.recovered_queue <-
      state.recovered_queue || state.has_queued_follow_up;
  if cmd.switches_session && state.has_queued_follow_up then
    emit state "resume_queue_after_dispatch";
  if state.user_turn_pending_or_running
     || (state.modal_or_popup_active
         && not state.active_view_is_status)
  then Drain_stop
  else
    match cmd.command_name with
    | "ide" | "status" | "daemon" | "rc" | "pwd" | "usage"
    | "debug-config" | "ps" | "stop" | "memory-drop"
    | "memory-update" | "mcp" | "apps" | "plugins" | "rollout"
    | "copy" | "raw" | "vim" | "daybreak" | "diff" | "app"
    | "rename" | "voice" | "recap" | "test-approval" ->
        Drain_continue
    | "cd" -> (
        match state.thread_id with
        | Some thread_id when can_change_working_directory thread_id
          ->
            Drain_stop
        | _ -> Drain_continue)
    | "worktree" ->
        if managed_worktree_available then Drain_stop
        else Drain_continue
    (* Rejected mode commands won't open settings to restart
       the queue. *)
    | ("goal" | "persistent") when state.active_side_conversation
      ->
        Drain_continue
    | _ -> Drain_stop

type queued_slash_prompt = {
  queued_text : string;
  queued_is_persistent_command : bool;
  queued_pending_pastes : (string * string) list;
}

(* parse_slash_name / find_slash_command are host hooks:
   [find_command] returns (descriptor, is_service_tier). *)
let submit_queued_slash_prompt state host ~parse_slash_name
    ~find_command ~can_change_working_directory
    ~managed_worktree_available ~active_mode_is_plan prompt =
  let source =
    if prompt.queued_is_persistent_command then begin
      if not state.persistent_mode_available then begin
        add_error state "Persistent mode is no longer available.";
        None
      end
      else Some Source_queued_persistent
    end
    else Some Source_queued
  in
  match source with
  | None -> Drain_continue
  | Some source -> (
      match parse_slash_name prompt.queued_text with
      | None ->
          emit state ("submit_user_message:" ^ prompt.queued_text);
          Drain_stop
      | Some (name, rest) ->
          if String.contains name '/' then begin
            emit state ("submit_user_message:" ^ prompt.queued_text);
            Drain_stop
          end
          else
            match find_command name source with
            | None ->
                add_info state
                  (Printf.sprintf
                     "Unrecognized command '/%s'. Type \"/\" for a \
                      list of supported commands."
                     name)
                  None;
                Drain_continue
            | Some (cmd, is_service_tier) ->
                if rest = "" then
                  if is_service_tier then begin
                    handle_service_tier_command_dispatch state
                      cmd.command_name;
                    Drain_continue
                  end
                  else begin
                    dispatch_command_from_source state host cmd
                      source;
                    match cmd.command_name with
                    | "resume" -> Drain_stop
                    (* The picker resumes the queue. *)
                    | "plan" when active_mode_is_plan ->
                        Drain_continue
                    | _ ->
                        queued_command_drain_result state cmd
                          ~can_change_working_directory
                          ~managed_worktree_available
                  end
                else if
                  (not cmd.supports_inline_args) || is_service_tier
                then begin
                  emit state
                    ("submit_user_message:" ^ prompt.queued_text);
                  Drain_stop
                end
                else begin
                  let trimmed_rest = Codex_markdown_table_render.trim_whitespace rest in
                  dispatch_prepared_command_with_args state host cmd
                    { prepared_args = trimmed_rest;
                      prepared_text_elements = [];
                      prepared_pending_pastes =
                        prompt.queued_pending_pastes;
                      prepared_local_images = [];
                      prepared_remote_image_urls = [];
                      prepared_mention_bindings = [];
                      prepared_source = Source_queued };
                  queued_command_drain_result state cmd
                    ~can_change_working_directory
                    ~managed_worktree_available
                end)
