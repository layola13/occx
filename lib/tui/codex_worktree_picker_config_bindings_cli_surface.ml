(* Managed-worktree picker, config-panel input, runtime
   keymap binding inventory and TUI CLI options surface.
   Upstream: chatwidget/worktree_picker.rs (8 residual
   declarations), config_panel/input.rs (8),
   keymap/bindings.rs (8) and cli.rs (8) non-test bodies at
   52baeae.  Host picker/config effects are explicit plans;
   titles, guard order and the action inventory follow
   upstream.  ococ overlap: tui_dialog picker shapes
   registered only; worktree/config/keymap policy is codex
   surface. *)

(* Upstream declarations transcribed: BROWSER_VIEW_ID, show_session_checkout_picker,
   open_session_checkout_picker, show_managed_worktree_picker,
   on_managed_worktrees_loaded, show_managed_worktree_actions,
   confirm_managed_worktree_removal, worktree_updated_ago,
   setting_index, observe_pending_handoff_key, update_config_panel,
   accepts_input_when_disconnected, config_editor_opened,
   interrupt_config_editor_transition, handle_key_release,
   observe_key_event_while_covered, KeymapContext, KeymapActionId,
   HIDE_ALL_SIDEBARS, RuntimeActionBinding,
   configured_binding_for_action, bindings_for_action,
   push_binding_for_action, runtime_action_bindings,
   InitialApprovalPreset, TuiSharedCliOptions, into_inner,
   augment_args, augment_args_for_update, from_arg_matches,
   update_from_arg_matches, mark_tui_args *)

(* ---- chatwidget/worktree_picker.rs ---- *)

let browser_view_id = "managed-worktrees"

let managed_worktree_available ~local_operations ~git_root =
  local_operations && git_root <> None

(* show_session_checkout_picker: alternate-backend New
   chooses checkout first; unavailable managed worktrees
   fall back to plain new/fork. *)
let show_session_checkout_picker_plan ~mode ~alternate_backend
    ~available =
  if mode = "New" && alternate_backend then
    `Choose_new_session_checkout
  else if not available then
    if mode = "New" then `New_session else `Fork_current_session
  else `Open_checkout_picker

(* open_session_checkout_picker items *)
let session_checkout_picker ~mode ~turn_pending =
  let title =
    if mode = "New" then "Where should the new conversation run?"
    else "Where should the forked conversation run?"
  in
  ( title,
    [ ("Use current Git worktree",
       "Keep using the current working directory", None);
      ("Create new Git worktree",
       "Create a separate checkout of this repository in another directory",
       if turn_pending then
         Some "Reopen this menu after the turn ends"
       else None) ] )

(* show_managed_worktree_picker *)
let show_managed_worktree_picker_plan ~available =
  if not available then
    `Error "Managed worktrees require a local Git repository."
  else
    `Show
      ( "Worktrees",
        [ ("Continue current conversation",
           "Preserve this conversation in the new checkout");
          ("Start new conversation",
           "Open a fresh conversation in the new checkout");
          ("Browse worktrees",
           "Resume an owner thread or copy a working directory") ] )

let worktree_loading_item = "Loading worktrees\xe2\x80\xa6"

(* on_managed_worktrees_loaded: stale request ids are
   ignored; a no-longer-current request or a browser view
   that is not active dismisses and clears; load errors
   report; subtitles split empty vs selectable. *)
let on_managed_worktrees_loaded_plan ~id_matches ~current
    ~dismissed_active ~load_error ~entry_count =
  if not id_matches then `Ignore
  else if (not current) || not dismissed_active then
    `Clear_and_dismiss
  else
    match load_error with
    | Some error ->
        `Error ("Cannot list managed worktrees: " ^ error)
    | None ->
        `Show
          (if entry_count = 0 then
             "No worktrees in this repository's configured pool"
           else
             "Select a worktree to resume, copy its path, or delete it")

(* Entry name/description by owner kind *)
let worktree_entry_label ~owner ~cwd ~title ~updated_ago =
  match owner with
  | "None" -> (cwd, "No attached thread \xc2\xb7 " ^ cwd)
  | "Unavailable" ->
      (cwd, "Owner thread unavailable \xc2\xb7 " ^ cwd)
  | "Archived" ->
      (title, "Archived \xc2\xb7 updated " ^ updated_ago ^ " \xc2\xb7 " ^ cwd)
  | _ -> (title, "updated " ^ updated_ago ^ " \xc2\xb7 " ^ cwd)

(* show_managed_worktree_actions: resume only for a
   resumable owner; copy disabled for non-UTF8 paths;
   delete disabled inside the checkout itself. *)
let show_managed_worktree_actions_plan ~current ~owner ~cwd_utf8
    ~inside_checkout ~title =
  if not current then `Ignore
  else
    `Show
      ( (match owner with
         | "Archived" | "Resumable" -> "Worktree: " ^ title
         | _ -> "Worktree"),
        (if owner = "Resumable" then [ "Resume owner thread" ]
         else [])
        @ [ "Copy working directory"; "Delete worktree" ],
        (if cwd_utf8 then None else Some "Path is not valid UTF-8"),
        if inside_checkout then
          Some "Switch to another checkout before deleting this one"
        else None )

(* confirm_managed_worktree_removal rechecks currency and
   containment; Cancel is first with no action. *)
let confirm_managed_worktree_removal_plan ~current
    ~inside_checkout =
  if (not current) || inside_checkout then `Ignore
  else
    `Confirm
      ( "Delete this worktree?",
        [ ("Cancel", None);
          ("Delete worktree",
           Some "Keeps thread history; may disrupt other sessions") ] )

(* worktree_updated_ago *)
let worktree_updated_ago ~updated_at ~now =
  let seconds = max 0 (now - updated_at) in
  if seconds < 60 then "just now"
  else if seconds < 3600 then
    Printf.sprintf "%dm ago" (seconds / 60)
  else if seconds < 86400 then
    Printf.sprintf "%dh ago" (seconds / 3600)
  else Printf.sprintf "%dd ago" (seconds / 86400)

(* ---- config_panel/input.rs ---- *)

(* setting_index: a non-empty search query indexes the
   flat list; otherwise the active tab (default
   Appearance) filters by section. *)
let setting_index ~query ~active_tab ~sections ~selected =
  if query <> None && query <> Some "" then
    if selected < List.length sections then Some selected else None
  else
    let tab = Option.value active_tab ~default:"Appearance" in
    let filtered =
      List.mapi (fun i section -> (i, section)) sections
      |> List.filter (fun (_, section) -> section = tab)
    in
    match List.nth_opt filtered selected with
    | Some (index, _) -> Some index
    | None -> None

(* activate: saving/editor-opening veto; toggles flip and
   save, editors hand off with the activation key,
   notification test fires, unmet dependents and
   unavailable settings are inert. *)
let config_activate_plan ~saving ~editor_opening ~value_kind
    ~enabled =
  if saving || editor_opening then `Ignore
  else
    match value_kind with
    | "Toggle" | "DependentToggleMet" -> `Save_toggle (not enabled)
    | "Editor" -> `Open_editor_handoff
    | "NotificationTest" -> `Test_notification
    | _ -> `Inert

(* observe_pending_handoff_key: any key during handoff is
   consumed; the same physical key marks seen, others
   inactive. *)
let observe_pending_handoff_key ~has_handoff ~same_physical =
  if not has_handoff then `Not_consumed
  else if same_physical then `Consumed_mark_seen
  else `Consumed_mark_inactive

(* update_config_panel preserves tab/selection/query,
   applies the notice, clears saving, rebuilds the picker. *)
let update_config_panel_effects =
  [ `Preserve_picker_state; `Rebuild_settings; `Clear_saving;
    `Rebuild_picker ]

let accepts_input_when_disconnected = true

(* config_editor_opened clears the handoff *)
let config_editor_opened_plan = [ `Clear_editor_opening ]

(* interrupt_config_editor_transition marks inactive *)
let interrupt_config_editor_transition_plan ~has_handoff =
  if has_handoff then [ `Mark_activation_inactive ] else []

(* handle_key_release: releasing the activation key marks
   the handoff inactive *)
let handle_key_release_plan ~has_handoff ~same_physical =
  if has_handoff && same_physical then
    [ `Mark_activation_inactive ]
  else []

(* observe_key_event_while_covered still observes handoff *)
let observe_key_event_while_covered ~has_handoff ~same_physical =
  observe_pending_handoff_key ~has_handoff ~same_physical

(* ---- keymap/bindings.rs ---- *)

type keymap_context =
  | Ctx_global
  | Ctx_chat
  | Ctx_voice
  | Ctx_composer
  | Ctx_editor
  | Ctx_vim_normal
  | Ctx_vim_operator
  | Ctx_vim_search
  | Ctx_vim_text_object
  | Ctx_pager
  | Ctx_list
  | Ctx_agents
  | Ctx_approval

let keymap_context_config_name = function
  | Ctx_global -> "global"
  | Ctx_chat | Ctx_voice -> "chat"
  | Ctx_composer -> "composer"
  | Ctx_editor -> "editor"
  | Ctx_vim_normal -> "vim_normal"
  | Ctx_vim_operator -> "vim_operator"
  | Ctx_vim_search -> "vim_search"
  | Ctx_vim_text_object -> "vim_text_object"
  | Ctx_pager -> "pager"
  | Ctx_list -> "list"
  | Ctx_agents -> "agents"
  | Ctx_approval -> "approval"

let allows_plain_chord_prefix = function
  | Ctx_vim_normal | Ctx_vim_operator | Ctx_vim_search
  | Ctx_vim_text_object ->
      true
  | _ -> false

let is_shared_main = function
  | Ctx_global | Ctx_chat | Ctx_voice | Ctx_composer -> true
  | _ -> false

let is_main_editor = function
  | Ctx_editor | Ctx_vim_normal | Ctx_vim_operator | Ctx_vim_search
  | Ctx_vim_text_object ->
      true
  | _ -> false

let keymap_context_overlaps a b =
  a = b
  || (match (a, b) with
      | Ctx_vim_search, (Ctx_vim_normal | Ctx_vim_operator)
      | (Ctx_vim_normal | Ctx_vim_operator), Ctx_vim_search
      | Ctx_voice, Ctx_pager
      | Ctx_pager, Ctx_voice
      | Ctx_list, Ctx_approval
      | Ctx_approval, Ctx_list
      | Ctx_list, Ctx_agents
      | Ctx_agents, Ctx_list
      | Ctx_chat, Ctx_list
      | Ctx_list, Ctx_chat ->
          true
      | _ -> false)
  || is_shared_main a && is_main_editor b
  || is_shared_main b && is_main_editor a
  || is_shared_main a && is_shared_main b

type keymap_action_id = {
  kai_context : keymap_context;
  kai_action : string;
}

let hide_all_sidebars =
  { kai_context = Ctx_global; kai_action = "hide_all_sidebars" }

let side_pane_actions =
  [ "focus_main_composer"; "focus_sidebar_content";
    "focus_sidebar_tabs"; "hide_pane"; "hide_all_sidebars";
    "close_sidebar_tab"; "sidebar_up"; "sidebar_down";
    "focus_pane_left"; "focus_pane_right"; "minimize_pane_width";
    "maximize_pane_width"; "equalize_pane_widths"; "resize_panes";
    "move_divider_left"; "move_divider_right"; "toggle_pane_zoom" ]

let is_side_pane id =
  id.kai_context = Ctx_global
  && List.mem id.kai_action side_pane_actions

let is_chat_scroll id =
  id.kai_context = Ctx_chat
  && (id.kai_action = "scroll_up" || id.kai_action = "scroll_down")

let is_main_chat_only id =
  is_chat_scroll id
  || id.kai_context = Ctx_chat && id.kai_action = "open_presets"

(* KeymapActionId.overlaps: side-pane actions stay live in
   lists/pagers; composer undo/redo never overlaps plain
   chord prefixes; chat yields to lists except activity /
   find / selection globals. *)
let keymap_action_overlaps a b =
  if
    is_side_pane a
    && (b.kai_context = Ctx_list || b.kai_context = Ctx_pager)
    || is_side_pane b
       && (a.kai_context = Ctx_list || a.kai_context = Ctx_pager)
  then true
  else
    let edit id =
      id.kai_context = Ctx_composer
      && (id.kai_action = "undo" || id.kai_action = "redo")
    in
    if
      edit a && allows_plain_chord_prefix b.kai_context
      || edit b && allows_plain_chord_prefix a.kai_context
    then false
    else
      match (a.kai_context, b.kai_context) with
      | Ctx_chat, Ctx_list -> not (is_main_chat_only a)
      | Ctx_list, Ctx_chat -> not (is_main_chat_only b)
      | Ctx_global, Ctx_list ->
          List.mem a.kai_action
            [ "focus_activity"; "find_transcript";
              "select_transcript" ]
      | Ctx_list, Ctx_global ->
          List.mem b.kai_action
            [ "focus_activity"; "find_transcript";
              "select_transcript" ]
      | _ -> keymap_context_overlaps a.kai_context b.kai_context

let keymap_config_path id =
  "tui.keymap." ^ keymap_context_config_name id.kai_context ^ "."
  ^ id.kai_action

type runtime_action_binding = {
  rab_id : keymap_action_id;
  rab_bindings : string list;
}

(* The single declared inventory: /keymap lookup and
   chord-prefix conflict detection inspect the same
   actions.  (config context, runtime context, actions;
   open_warnings is runtime-only.) *)
let runtime_action_inventory =
  [ ("global", Ctx_global,
     [ "change_host"; "choose_cloud_environment"; "open_agents";
       "open_transcript"; "find_transcript"; "select_transcript";
       "focus_activity"; "focus_main_composer";
       "focus_sidebar_content"; "focus_sidebar_tabs"; "hide_pane";
       "hide_all_sidebars"; "close_sidebar_tab"; "sidebar_up";
       "sidebar_down"; "focus_pane_left"; "focus_pane_right";
       "minimize_pane_width"; "maximize_pane_width";
       "equalize_pane_widths"; "resize_panes"; "move_divider_left";
       "move_divider_right"; "toggle_pane_zoom"; "open_warnings";
       "open_external_editor"; "copy"; "clear_terminal";
       "toggle_vim_mode"; "toggle_fast_mode"; "toggle_raw_output";
       "toggle_side_conversation" ]);
    ("chat", Ctx_chat,
     [ "scroll_up"; "scroll_down"; "open_presets"; "toggle_voice";
       "interrupt_turn"; "decrease_reasoning_effort";
       "increase_reasoning_effort"; "previous_permission_mode";
       "next_permission_mode"; "edit_queued_message";
       "prompt_stack_back"; "skip_question" ]);
    ("chat", Ctx_voice, [ "toggle_voice_mute" ]);
    ("composer", Ctx_composer,
     [ "submit"; "queue"; "toggle_shortcuts";
       "history_search_previous"; "history_search_next"; "undo";
       "redo" ]);
    ("editor", Ctx_editor,
     [ "insert_newline"; "move_left"; "move_right"; "move_up";
       "move_down"; "move_word_left"; "move_word_right";
       "move_line_start"; "move_line_end"; "delete_backward";
       "delete_forward"; "delete_backward_word";
       "delete_forward_word"; "kill_line_start"; "kill_whole_line";
       "kill_line_end"; "yank" ]);
    ("vim_normal", Ctx_vim_normal,
     [ "enter_insert"; "append_after_cursor"; "append_line_end";
       "insert_line_start"; "open_line_below"; "open_line_above";
       "enter_replace_mode"; "move_left"; "move_right"; "move_up";
       "move_down"; "move_word_forward"; "move_word_backward";
       "move_word_end"; "move_line_start"; "move_line_end";
       "find_forward"; "find_backward"; "till_forward";
       "till_backward"; "jump_top"; "jump_bottom"; "delete_char";
       "replace_char"; "toggle_case"; "repeat_last_change";
       "substitute_char"; "delete_to_line_end";
       "change_to_line_end"; "yank_line"; "paste_before";
       "delete_char_backward"; "substitute_line"; "paste_after";
       "start_delete_operator"; "start_yank_operator";
       "start_change_operator"; "undo"; "redo"; "cancel_operator" ]);
    ("vim_search", Ctx_vim_search,
     [ "forward"; "backward"; "next"; "previous" ]);
    ("vim_operator", Ctx_vim_operator,
     [ "delete_line"; "yank_line"; "motion_left"; "motion_right";
       "motion_up"; "motion_down"; "motion_word_forward";
       "motion_word_backward"; "motion_word_end";
       "motion_line_start"; "motion_line_end"; "motion_find_forward";
       "motion_find_backward"; "motion_till_forward";
       "motion_till_backward"; "motion_jump_top";
       "motion_jump_bottom"; "select_inner_text_object";
       "select_around_text_object"; "cancel" ]);
    ("vim_text_object", Ctx_vim_text_object,
     [ "word"; "big_word"; "parentheses"; "brackets"; "braces";
       "double_quote"; "single_quote"; "backtick"; "cancel" ]);
    ("pager", Ctx_pager,
     [ "scroll_up"; "scroll_down"; "page_up"; "page_down";
       "half_page_up"; "half_page_down"; "jump_top"; "jump_bottom";
       "close"; "close_transcript"; "find"; "mark_markdown" ]);
    ("list", Ctx_list,
     [ "move_up"; "move_down"; "move_left"; "move_right"; "page_up";
       "page_down"; "jump_top"; "jump_bottom"; "accept"; "cancel" ]);
    ("agents", Ctx_agents,
     [ "next_group"; "previous_group"; "resume"; "search";
       "new_task"; "new_worktree"; "fork"; "rename"; "stop";
       "archive"; "delete"; "hide"; "toggle_pin"; "toggle_grouping" ]);
    ("approval", Ctx_approval,
     [ "open_fullscreen"; "open_thread"; "approve";
       "approve_for_session"; "approve_for_prefix"; "deny";
       "decline"; "cancel" ]) ]

let runtime_only_actions = [ ("global", "open_warnings") ]

let keymap_action_id ~context ~action =
  let rec search = function
    | [] -> None
    | (config_context, runtime_context, actions) :: rest ->
        if config_context = context && List.mem action actions then
          Some { kai_context = runtime_context; kai_action = action }
        else search rest
  in
  search runtime_action_inventory

(* configured_binding_for_action: composer submit/queue/
   toggle_shortcuts fall back to the global slot when
   unset; runtime-only actions have no configured slot. *)
let configured_binding_for_action ~composer_unset id =
  let config_context = keymap_context_config_name id.kai_context in
  if
    config_context = "composer"
    && List.mem id.kai_action
         [ "submit"; "queue"; "toggle_shortcuts" ]
    && composer_unset id.kai_action
  then Some ("global", id.kai_action)
  else if List.mem (config_context, id.kai_action) runtime_only_actions
  then None
  else
    match
      keymap_action_id ~context:config_context ~action:id.kai_action
    with
    | Some _ -> Some (config_context, id.kai_action)
    | None -> None

(* bindings_for_action: global leader is special; other
   actions expose user bindings only. *)
let bindings_for_action ~context ~action ~lookup =
  if context = "global" && action = "leader" then
    Some (lookup "chords.leader")
  else
    match keymap_action_id ~context ~action with
    | Some _ -> Some (lookup (context ^ "." ^ action))
    | None -> None

(* push_binding_for_action appends an internal dispatch
   binding; unknown actions report false. *)
let push_binding_for_action ~bindings id binding =
  let config_context = keymap_context_config_name id.kai_context in
  match
    keymap_action_id ~context:config_context ~action:id.kai_action
  with
  | None -> (bindings, false)
  | Some _ -> (bindings @ [ binding ], true)

(* runtime_action_bindings iterates the inventory in
   declaration order *)
let runtime_action_bindings ~lookup =
  List.concat_map
    (fun (config_context, runtime_context, actions) ->
      List.map
        (fun action ->
          { rab_id =
              { kai_context = runtime_context; kai_action = action };
            rab_bindings = lookup (config_context ^ "." ^ action) })
        actions)
    runtime_action_inventory

(* ---- cli.rs ---- *)

type initial_approval_preset = {
  iap_config : (string * string) list;
  iap_overrides_root_permissions : bool;
}

type tui_shared_cli_options = { tsco_inner : string list }

(* into_inner *)
let into_inner options = options.tsco_inner

(* augment_args / augment_args_for_update both mark TUI
   args after delegating to SharedCliOptions *)
let augment_args_plan = [ `Shared_augment; `Mark_tui_args ]

let augment_args_for_update_plan =
  [ `Shared_augment_for_update; `Mark_tui_args ]

(* from_arg_matches / update_from_arg_matches delegate *)
let from_arg_matches_plan = [ `Shared_from_matches; `Wrap ]

let update_from_arg_matches_plan = [ `Shared_update_from_matches ]

(* mark_tui_args: bypass and auto-review conflict with
   --ask-for-approval; auto-review help is verbatim. *)
let mark_tui_args_conflicts =
  [ ("dangerously_bypass_approvals_and_sandbox", "approval_policy");
    ("auto_review", "approval_policy") ]

let auto_review_help =
  "Route approval requests through automatic review using the workspace-write sandbox. Applies to the initial conversation only. With `codex agents`, applies throughout the session."

let mark_tui_args args =
  args @ [ "conflicts:dangerously_bypass_approvals_and_sandbox";
           "conflicts:auto_review" ]
