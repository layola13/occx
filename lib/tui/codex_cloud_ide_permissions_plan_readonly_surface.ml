(* Cloud plugins popup, IDE context command, permission
   profile menu, plan implementation prompt and read-only
   thread view surface.  Upstream: chatwidget/
   cloud_plugins.rs (7 residual declarations),
   chatwidget/ide_context.rs (7), chatwidget/
   permissions_menu.rs (7), chatwidget/
   plan_implementation.rs (7 constants) and chatwidget/
   read_only.rs (6 non-test; its cfg(test) helper stays
   registered) bodies at 52baeae.  Host widget effects are
   explicit plans; guard order and wording follow
   upstream.  ococ overlap: tui_dialog/mini picker shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: CLOUD_PLUGINS_VIEW_ID,
   CLOUD_PLUGINS_LOADING_VIEW_ID, open_cloud_plugins_popup,
   on_cloud_plugin_mentions_loaded, show_cached_cloud_plugins,
   open_cloud_plugin_detail, cloud_plugins_popup_params,
   IdeContextState, mark_available, handle_ide_command,
   handle_ide_command_args, maybe_apply_ide_context,
   add_ide_context_status_message,
   sync_ide_context_status_indicator,
   permission_preset_description, auto_review_available,
   cyber_model_approval_reviewer,
   try_select_permission_profile,
   open_permission_profiles_popup,
   builtin_permission_mode_selection_item,
   permission_profile_selection_item,
   PLAN_IMPLEMENTATION_TITLE, PLAN_IMPLEMENTATION_YES,
   PLAN_IMPLEMENTATION_CLEAR_CONTEXT, PLAN_IMPLEMENTATION_NO,
   PLAN_IMPLEMENTATION_CODING_MESSAGE,
   PLAN_IMPLEMENTATION_DEFAULT_UNAVAILABLE,
   PLAN_IMPLEMENTATION_NO_APPROVED_PLAN, blocked_thread_view,
   blocked_thread_command_center_key,
   blocked_thread_command_center_key_pressed,
   show_read_only_thread, is_external_writer_view,
   is_archived_view *)

(* ---- chatwidget/cloud_plugins.rs ---- *)

let cloud_plugins_view_id = "cloud-plugins"
let cloud_plugins_loading_view_id = "cloud-plugins-loading"

type cloud_plugin = {
  cp_config_name : string;
  cp_display_name : string;
  cp_description : string option;
}

type selection_item = {
  si_name : string;
  si_description : string option;
  si_search_value : string option;
  si_is_current : bool;
  si_is_disabled : bool;
  si_disabled_reason : string option;
  si_dismiss_on_select : bool;
  si_action : string option;
}

let selection_item name =
  { si_name = name;
    si_description = None;
    si_search_value = None;
    si_is_current = false;
    si_is_disabled = false;
    si_disabled_reason = None;
    si_dismiss_on_select = false;
    si_action = None }

type popup_params = {
  pp_view_id : string option;
  pp_title : string option;
  pp_subtitle : string option;
  pp_is_searchable : bool;
  pp_auto_number_shortcuts : bool;
  pp_search_placeholder : string option;
  pp_items : selection_item list;
}

(* cloud_plugins_popup_params: rows can only target a live
   thread, so plugins filter out without one; loading keeps
   the loading view id, a non-empty list is searchable
   without auto-number shortcuts, anything else is one
   disabled status row. *)
let cloud_plugins_popup_params ~thread_id result =
  let result =
    match result with
    | Ok (Some _plugins) when thread_id = None -> Ok None
    | other -> other
  in
  let base =
    { pp_view_id =
        (match result with
         | Ok None -> Some cloud_plugins_loading_view_id
         | _ -> None);
      pp_title = Some "Cloud plugins";
      pp_subtitle = None;
      pp_is_searchable = false;
      pp_auto_number_shortcuts = true;
      pp_search_placeholder = None;
      pp_items = [] }
  in
  match (result, thread_id) with
  | Ok (Some plugins), Some _ when plugins <> [] ->
      { base with
        pp_view_id = Some cloud_plugins_view_id;
        pp_subtitle = Some "Select a plugin to view details.";
        pp_is_searchable = true;
        pp_auto_number_shortcuts = false;
        pp_search_placeholder = Some "Type to search plugins";
        pp_items =
          List.map
            (fun plugin ->
              { (selection_item plugin.cp_display_name) with
                si_description = plugin.cp_description;
                si_search_value =
                  Some
                    (Printf.sprintf "%s %s %s"
                       plugin.cp_display_name plugin.cp_config_name
                       (Option.value plugin.cp_description
                          ~default:""));
                si_dismiss_on_select = true;
                si_action =
                  Some
                    ("OpenCloudPluginDetail:"
                     ^ plugin.cp_config_name) })
            plugins }
  | _ ->
      let status =
        match result with
        | Ok None -> "Loading your ChatGPT plugins\xe2\x80\xa6"
        | Ok (Some _) ->
            "No installed ChatGPT plugins are available."
        | Error error ->
            "Could not load your ChatGPT plugins. " ^ error
      in
      { base with
        pp_items =
          [ { (selection_item status) with si_is_disabled = true } ]
      }

(* open_cloud_plugins_popup opens loading; the cached
   variant opens the mention inventory directly. *)
let open_cloud_plugins_popup ~thread_id =
  cloud_plugins_popup_params ~thread_id (Ok None)

let show_cached_cloud_plugins ~thread_id ~plugins =
  cloud_plugins_popup_params ~thread_id (Ok (Some plugins))

(* on_cloud_plugin_mentions_loaded: a changed sign-in gets
   its own wording; mentions update first, then an active
   modal swaps the list view (sign-in change) and always
   the loading view. *)
let on_cloud_plugin_mentions_loaded ~sign_in_changed ~error
    ~has_active_modal =
  let error =
    Option.map
      (fun err ->
        if sign_in_changed then
          "Your ChatGPT sign-in changed. Reopen Cloud to load \
           plugins."
        else err)
      error
  in
  [ "on_plugin_mentions_loaded" ]
  @ (if not has_active_modal then []
     else
       (if sign_in_changed && error <> None then
          [ "replace:" ^ cloud_plugins_view_id ]
        else [])
       @ [ "replace:" ^ cloud_plugins_loading_view_id ])

(* open_cloud_plugin_detail: no thread is a no-op; an
   unknown plugin falls back to the cached list; detail is
   title/subtitle plus one Back row. *)
let open_cloud_plugin_detail ~thread_id ~plugins ~plugin_id =
  match thread_id with
  | None -> `Noop
  | Some _ -> (
      match
        List.find_opt
          (fun p -> p.cp_config_name = plugin_id)
          plugins
      with
      | None -> `Show_cached
      | Some plugin ->
          `Detail
            { pp_view_id = Some cloud_plugins_view_id;
              pp_title = Some plugin.cp_display_name;
              pp_subtitle = plugin.cp_description;
              pp_is_searchable = false;
              pp_auto_number_shortcuts = true;
              pp_search_placeholder = None;
              pp_items =
                [ { (selection_item "Back to plugins") with
                    si_description =
                      Some "Return to the plugin list";
                    si_dismiss_on_select = true;
                    si_action = Some "OpenCloudPluginsList" } ] })

(* ---- chatwidget/ide_context.rs ---- *)

type ide_context_state = {
  ics_enabled : bool;
  ics_prompt_fetch_warned : bool;
}

let ide_context_default =
  { ics_enabled = false; ics_prompt_fetch_warned = false }

(* enable/disable both reset the fetch warning;
   mark_available only resets the warning. *)
let ide_enable _ =
  { ics_enabled = true; ics_prompt_fetch_warned = false }

let ide_disable _ =
  { ics_enabled = false; ics_prompt_fetch_warned = false }

let mark_available state =
  { state with ics_prompt_fetch_warned = false }

let sync_ide_context_status_indicator state = state.ics_enabled

(* handle_ide_command toggles; turning off syncs the
   indicator and reports, turning on goes through the
   status probe. *)
let handle_ide_command state =
  if state.ics_enabled then
    ( ide_disable state,
      [ "sync_indicator"; "info:IDE context is off." ] )
  else (ide_enable state, [ "add_status_message" ])

(* handle_ide_command_args: case-insensitive on/off/status,
   empty toggles, anything else is a usage error. *)
let handle_ide_command_args state args =
  match String.lowercase_ascii args with
  | "" -> handle_ide_command state
  | "on" -> (ide_enable state, [ "add_status_message" ])
  | "off" ->
      ( ide_disable state,
        [ "sync_indicator"; "info:IDE context is off." ] )
  | "status" -> (state, [ "add_status_message" ])
  | _ -> (state, [ "error:Usage: /ide [on|off|status]" ])

(* maybe_apply_ide_context: disabled is None; a fresh fetch
   marks available and folds into the prompt; a failure
   warns once with the skip hint and leaves items alone. *)
let maybe_apply_ide_context state fetch =
  if not state.ics_enabled then (state, None, [])
  else
    match fetch with
    | Ok applied ->
        ( mark_available state,
          applied,
          [ "sync_indicator"; "apply_to_user_input" ] )
    | Error hint ->
        if state.ics_prompt_fetch_warned then
          (state, None, [ "sync_indicator" ])
        else
          ( { state with ics_prompt_fetch_warned = true },
            None,
            [ "sync_indicator";
              "info:IDE context was skipped for this message.:"
              ^ hint ] )

(* add_ide_context_status_message: off reports off; on
   probes -- prompt context, connected-only, or disable
   with the user-facing hint on failure. *)
let add_ide_context_status_message state fetch =
  if not state.ics_enabled then
    (state, [ "sync_indicator"; "info:IDE context is off." ])
  else
    match fetch with
    | Ok has_prompt_context ->
        ( mark_available state,
          [ "sync_indicator";
            "info:IDE context is on.:"
            ^ (if has_prompt_context then
                 "Future messages will include your current IDE \
                  selection and open tabs."
               else "Connected to your IDE.") ] )
    | Error hint ->
        ( ide_disable state,
          [ "sync_indicator";
            "info:IDE context could not be enabled.:" ^ hint ] )

(* ---- chatwidget/permissions_menu.rs ---- *)

let permission_preset_description ~id ~description =
  match id with
  | "read-only" ->
      "Read workspace files, with approval required for edits \
       or internet access"
  | "auto" ->
      "Read and edit workspace files and run commands, with \
       approval required for internet access or edits outside \
       the workspace"
  | "full-access" ->
      "Use with caution: Codex can edit files outside this \
       workspace and access the internet without approval"
  | _ -> description

(* cyber_model_approval_reviewer: OnRequest must be
   settable at all; AutoReview needs the guardian feature
   and reviewer permission, else User; the chosen reviewer
   must itself be settable. *)
let cyber_model_approval_reviewer ~on_request_settable
    ~guardian_enabled ~auto_review_settable ~user_settable =
  if not on_request_settable then None
  else
    let reviewer =
      if guardian_enabled && auto_review_settable then
        "AutoReview"
      else "User"
    in
    let settable =
      if reviewer = "AutoReview" then auto_review_settable
      else user_settable
    in
    if settable then Some reviewer else None

let auto_review_available reviewer = reviewer = Some "AutoReview"

let approve_for_me_unavailable =
  "Approve for me is unavailable. Run `/permissions` to see \
   available profiles."

(* try_select_permission_profile guard order: approve-for-me
   feature gate, alias to the workspace profile, known
   profile, requested-or-preset policy/reviewer, reviewer
   feature gate again, discovery disabled reason, then
   preset action or direct selection event. *)
let try_select_permission_profile ~profile_id
    ~guardian_enabled ~known_profiles ~preset_id
    ~requested_policy ~preset_policy ~requested_reviewer
    ~disabled_reason ~preset_has_action =
  if profile_id = ":approve-for-me" && not guardian_enabled then
    Error approve_for_me_unavailable
  else
    let reviewer =
      if profile_id = ":approve-for-me" then "AutoReview"
      else "User"
    in
    let resolved =
      match profile_id with
      | ":ask-for-approval" | ":approve-for-me" -> ":workspace"
      | id -> id
    in
    if not (List.mem resolved known_profiles) then
      Error
        (Printf.sprintf
           "Unknown permission profile `%s`. Run `/permissions` \
            to see available profiles."
           resolved)
    else
      let policy =
        match requested_policy with
        | Some _ -> requested_policy
        | None -> preset_policy
      in
      let approvals_reviewer =
        match requested_reviewer with
        | Some _ -> requested_reviewer
        | None ->
            if preset_id <> None then Some reviewer else None
      in
      if approvals_reviewer = Some "AutoReview"
         && not guardian_enabled
      then Error approve_for_me_unavailable
      else
        match disabled_reason with
        | Some reason ->
            Error
              (Printf.sprintf
                 "Permission profile `%s` is unavailable: %s."
                 resolved reason)
        | None ->
            let label =
              match (preset_id, approvals_reviewer) with
              | Some "auto", Some "AutoReview" ->
                  "Approve for me"
              | Some "auto", _ -> "Ask for approval"
              | Some id, _ -> id
              | None, _ -> resolved
            in
            if preset_id <> None && not preset_has_action then
              Error ""
            else
              Ok
                ( resolved,
                  policy,
                  approvals_reviewer,
                  label,
                  if preset_id <> None then "preset_action"
                  else "SelectPermissionProfile" )

(* open_permission_profiles_popup: the three built-in
   presets must exist (internal errors otherwise); order is
   workspace, approve-for-me when guardian is on,
   full-access, read-only, then non-colon configured
   profiles; an empty catalog clears items and subtitles,
   and a vanished active profile is appended disabled. *)
let permission_popup_order ~guardian_enabled ~configured_ids =
  [ ":workspace" ]
  @ (if guardian_enabled then [ ":workspace(auto-review)" ]
     else [])
  @ [ ":danger-full-access"; ":read-only" ]
  @ List.filter
      (fun id ->
        String.length id = 0 || id.[0] <> ':')
      configured_ids

let permission_popup_missing_preset ~has_read_only ~has_auto
    ~has_full_access =
  if not has_read_only then
    Some "Internal error: missing the 'read-only' approval preset."
  else if not has_auto then
    Some "Internal error: missing the 'auto' approval preset."
  else if not has_full_access then
    Some
      "Internal error: missing the 'full-access' approval preset."
  else None

let permission_popup_subtitle ~profiles_empty =
  if profiles_empty then
    Some "No permission profiles returned by the server."
  else None

let vanished_active_item ~active_id ~known_ids ~any_current =
  match active_id with
  | Some id
    when not (List.mem id known_ids) && not any_current ->
      Some
        { (selection_item id) with
          si_description = Some "Current permission profile";
          si_is_current = true;
          si_dismiss_on_select = true;
          si_disabled_reason =
            Some "Not available on this server" }
  | _ -> None

(* builtin_permission_mode_selection_item: auto splits into
   approve/ask labels by reviewer; current requires profile
   match (or preset match without an active profile) plus
   approval and reviewer equality. *)
let builtin_permission_label ~preset_id ~reviewer ~label =
  match (preset_id, reviewer) with
  | "auto", "AutoReview" -> "Approve for me"
  | "auto", "User" -> "Ask for approval"
  | _ -> label

let builtin_permission_is_current ~active_id ~id
    ~preset_matches ~current_approval ~approval
    ~current_reviewer ~reviewer =
  (match active_id with
   | Some active -> active = id
   | None -> preset_matches)
  && current_approval = approval
  && current_reviewer = reviewer

(* permission_profile_selection_item: configured profiles
   carry no policy/reviewer override; the id is the label. *)
let permission_profile_selection_item ~label ~id ~description
    ~active_id ~disabled_reason =
  { (selection_item label) with
    si_description = Some description;
    si_is_current = active_id = Some id;
    si_dismiss_on_select = true;
    si_disabled_reason = disabled_reason;
    si_action = Some ("SelectPermissionProfile:" ^ id) }

(* ---- chatwidget/plan_implementation.rs ---- *)

let plan_implementation_title = "Implement this plan?"
let plan_implementation_yes = "Yes, implement this plan"
let plan_implementation_clear_context =
  "Yes, clear context and implement"

let plan_implementation_no = "No, stay in Plan mode"
let plan_implementation_coding_message = "Implement the plan."

let plan_implementation_default_unavailable =
  "Default mode unavailable"

let plan_implementation_no_approved_plan =
  "No approved plan available"

(* The confirmation prompt: implement needs the default
   mask; clear-context additionally needs a non-blank
   approved plan; the usage label only changes copy. *)
let plan_implementation_items ~has_default_mask
    ~plan_markdown ~usage_label =
  let implement_disabled =
    if has_default_mask then None
    else Some plan_implementation_default_unavailable
  in
  let clear_disabled =
    if not has_default_mask then
      Some plan_implementation_default_unavailable
    else
      match plan_markdown with
      | Some plan
        when Codex_markdown_table_render.trim_whitespace plan
             <> "" ->
          None
      | _ -> Some plan_implementation_no_approved_plan
  in
  [ { (selection_item plan_implementation_yes) with
      si_description =
        Some "Switch to Default and start coding";
      si_dismiss_on_select = true;
      si_disabled_reason = implement_disabled;
      si_action =
        (if has_default_mask then
           Some
             ("FollowTranscript+SubmitUserMessageWithMode:"
              ^ plan_implementation_coding_message)
         else None) };
    { (selection_item plan_implementation_clear_context) with
      si_description =
        Some
          (match usage_label with
           | Some label ->
               Printf.sprintf
                 "Start a fresh thread (current context: %s)"
                 label
           | None -> "Fresh thread with this plan");
      si_dismiss_on_select = true;
      si_disabled_reason = clear_disabled;
      si_action =
        (if clear_disabled = None then
           Some "ImplementPlanInFreshSession"
         else None) };
    { (selection_item plan_implementation_no) with
      si_description = Some "Continue planning with the model";
      si_dismiss_on_select = true } ]

(* ---- chatwidget/read_only.rs ---- *)

type read_only_thread = External_writer | Archived | Unarchived

let read_only_message = function
  | External_writer ->
      "Close it there and press R to continue here."
  | Unarchived ->
      "Check the conversation\xe2\x80\x99s status before trying \
       to resume it again."
  | Archived ->
      "Press U to unarchive this thread and continue here."

let read_only_action = function
  | External_writer | Unarchived -> ("r", "retry")
  | Archived -> ("u", "unarchive")

type blocked_thread_view =
  | Blocked_provider_error of string
  | Blocked_read_only of read_only_thread

(* blocked_thread_view: provider error wins over read-only. *)
let blocked_thread_view ~provider_error ~read_only =
  match provider_error with
  | Some error -> Some (Blocked_provider_error error)
  | None -> Option.map (fun r -> Blocked_read_only r) read_only

(* Fixed recovery/exit keys are reserved before configurable
   navigation; only a press of an unreserved available
   navigation key reaches the command center. *)
let blocked_thread_command_center_key_pressed view ~kind ~code
    ~modifiers ~has_rollout ~navigation_available =
  let reserved =
    match view with
    | None -> false
    | Some (Blocked_provider_error _) ->
        modifiers = []
        && (code = "Esc" || code = "n"
            || (code = "c" && has_rollout))
    | Some (Blocked_read_only reason) -> (
        match code with
        | "c" | "C" ->
            List.filter (fun m -> m <> "SHIFT") modifiers
            = [ "CONTROL" ]
        | "Esc" -> modifiers = []
        | ch
          when String.length ch = 1
               && List.for_all
                    (fun m -> m = "SHIFT")
                    modifiers -> (
            match Char.lowercase_ascii ch.[0] with
            | 'q' -> true
            | 'f' -> reason = External_writer
            | 'u' -> reason = Archived
            | 'r' -> reason <> Archived
            | _ -> false)
        | _ -> false)
  in
  view <> None && kind = "Press" && not reserved
  && navigation_available

(* blocked_thread_command_center_key is the navigation hint
   whose key passes the predicate above. *)
let blocked_thread_command_center_key ~hint_for = hint_for

(* show_read_only_thread freezes the view in order: cancel
   image submission, block input and queue autosend,
   restore the initial message to the composer, pause,
   collapse questions, freeze the active cell snapshot,
   disable composer input, redraw.  Drafts are preserved. *)
let show_read_only_thread_plan =
  [ "cancel_image_submission"; "blocks_direct_input=true";
    "suppress_queue_autosend=true";
    "set_initial_user_message_submit_suppressed(true)";
    "restore_user_message_to_composer"; "pause_unavailable_thread";
    "questions.set_expanded(false)"; "freeze_snapshot";
    "set_composer_input_enabled(false)"; "request_redraw" ]

let is_external_writer_view read_only =
  read_only = Some External_writer

let is_archived_view read_only = read_only = Some Archived
