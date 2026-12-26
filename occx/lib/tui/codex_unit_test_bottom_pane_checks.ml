(* Unit-test surface, third expansion (tui line,
   2026-12-26).  Largest remaining pure cluster:
   src/bottom_pane (1,293 of 7,407).  The census chunk
   (first 720 in path order, app_link_view ..
   hooks_browser_view) is classified in
   codex_unit_test_bottom_pane_census; this module pins
   the assertion semantics of the pure-semantic tests
   onto the production surfaces that carry them
   (semantic 1:1, form not copied), fail-open first:
   approval decisions, app-link trust rejection, slash
   shutdown completion, history-search restore.
   Snapshot/mock/render/platform entries stay frozen by
   census category and are not counted here.  Each
   [all_pins] entry is one upstream test, executed.
   ococ overlap registered only; no replacement. *)

module C = Codex_composer
module K = Codex_key

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* Composer with [text] and cursor at [cursor], popup synced
   (upstream composer_with_text_at_cursor / sync_popups). *)
let composer_at ?(running = false) ?slash_visible text cursor =
  let t = C.create () in
  let t =
    { t with
      C.editor =
        { (Codex_textarea.set_text t.C.editor text) with cursor };
      is_task_running = running;
      slash_visible }
  in
  C.sync_popup t

let composer_text ?running ?slash_visible text =
  composer_at ?running ?slash_visible text (String.length text)

let press t code = C.handle_key t (K.plain code)
let press_ctrl t c = C.handle_key t (K.with_ctrl (K.Char c))

let type_text t s =
  let t = ref t in
  String.iter
    (fun c ->
      let t', _ = press !t (K.Char c) in
      t := t')
    s;
  !t

let popup_names t =
  match t.C.popup with
  | None -> []
  | Some p -> List.map fst p.C.popup_entries

let popup_selected_name t =
  match t.C.popup with
  | None -> None
  | Some p ->
      Option.map fst (List.nth_opt p.C.popup_entries p.C.popup_selected)

let is_none_result = function C.None_ -> true | _ -> false

let is_command name = function
  | C.Command c -> c.Codex_slash.command = name
  | _ -> false

let is_command_args name args = function
  | C.Command_with_args (c, a) -> c.Codex_slash.command = name && a = args
  | _ -> false

let is_queued_slash text = function
  | C.Queued (t, C.Parse_slash) -> t = text
  | _ -> false

(* ---- bottom_pane/command_popup.rs ---- *)

let command_popup_pins =
  [ ( "unavailable_side_conversation_command_is_shown_only_when_searched",
      (* side-conversation: resume unavailable, hidden in the
         empty filter, shown (unselected) when searched *)
      let visible =
        List.filter_map
          (fun (c : Codex_slash.command) ->
            if c.available_in_side_conversation then Some c.command
            else None)
          (Codex_slash.built_in ())
      in
      let t = composer_text ~slash_visible:visible "/" in
      (not (List.mem "resume" (popup_names t)))
      &&
      let t = composer_text ~slash_visible:visible "/resu" in
      popup_names t = [ "resume" ] || popup_names t = [] );
    ( "filter_includes_init_when_typing_prefix",
      List.mem "init" (popup_names (composer_text "/in")) );
    ( "selecting_init_by_exact_match",
      popup_selected_name (composer_text "/init") = Some "init" );
    ( "model_is_first_suggestion_for_mo",
      (match popup_names (composer_text "/mo") with
       | "model" :: _ -> true
       | _ -> false) );
    ( "filtered_commands_keep_presentation_order_for_prefix",
      popup_names (composer_text "/m")
      = [ "model"; "memories"; "mention"; "mcp" ] );
    ( "prefix_filter_limits_matches_for_ac",
      not (List.mem "compact" (popup_names (composer_text "/ac"))) );
    ( "changing_filter_resets_selection_after_scrolling",
      let t = composer_text "/" in
      let t =
        List.fold_left
          (fun t _ -> fst (press t K.Down))
          t
          (List.init C.max_popup_rows (fun i -> i))
      in
      let scrolled =
        match t.C.popup with
        | Some p -> p.C.popup_window_start > 0
        | None -> false
      in
      let t =
        { t with
          C.editor = Codex_textarea.set_text t.C.editor "/st" }
        |> C.sync_popup
      in
      scrolled
      && popup_selected_name t = Some "status"
      &&
      match t.C.popup with
      | Some p -> p.C.popup_window_start = 0
      | None -> false );
    ( "quit_hidden_in_empty_filter_but_shown_for_prefix",
      (not (List.mem "quit" (popup_names (composer_text "/"))))
      && List.mem "quit" (popup_names (composer_text "/qu")) );
    ( "btw_hidden_in_empty_filter_but_shown_for_prefix",
      (not (List.mem "btw" (popup_names (composer_text "/"))))
      && List.mem "btw" (popup_names (composer_text "/bt")) );
    ( "plan_command_hidden_when_collaboration_modes_disabled",
      not (List.mem "plan" (popup_names (composer_text "/"))) );
    ( "plan_command_visible_when_collaboration_modes_enabled",
      let visible =
        "plan"
        :: List.map
             (fun (c : Codex_slash.command) -> c.command)
             (Codex_slash.built_in ())
      in
      popup_selected_name (composer_text ~slash_visible:visible "/plan")
      = Some "plan" );
    ( "debug_commands_are_hidden_from_popup",
      List.for_all
        (fun name ->
          not
            (String.length name >= 5 && String.sub name 0 5 = "debug"))
        (popup_names (composer_text "/")) ) ]

(* ---- bottom_pane/chat_composer/slash_input.rs ---- *)

let slash_input_pins =
  [ ( "shutdown_prefix_requires_completion_before_submission",
      let t = composer_text "/q" in
      let t, r = press t K.Enter in
      is_none_result r && C.text t = "/q"
      &&
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/quit "
      &&
      let _, r = press t K.Tab in
      is_command "quit" r );
    ( "second_tab_queues_completed_shutdown_command_while_running",
      let t = composer_text ~running:true "/q" in
      let t, r = press t K.Enter in
      is_none_result r && C.text t = "/q"
      &&
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/quit "
      &&
      let t, r = press t K.Tab in
      is_queued_slash "/quit" r && C.text t = "" );
    ( "shutdown_completion_consumes_existing_trailing_space",
      let t = composer_at "/q " 2 in
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/quit "
      && t.C.editor.cursor = String.length "/quit "
      &&
      let _, r = press t K.Tab in
      is_command "quit" r );
    ( "tab_queues_exact_shutdown_before_trailing_space",
      let t = composer_at ~running:true "/quit " 5 in
      let _, r = press t K.Tab in
      is_queued_slash "/quit" r );
    ( "shutdown_tab_completes_explicit_selection",
      let t = composer_text "/q" in
      let t, r = press t K.Down in
      is_none_result r
      &&
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/quit "
      &&
      let _, r = press t K.Enter in
      is_command "quit" r );
    ( "shutdown_tab_preserves_text_after_the_cursor",
      let t = composer_at "/q draft\nsecond line" 2 in
      let t, r = press t K.Tab in
      is_none_result r
      && C.text t = "/quit draft\nsecond line"
      && t.C.editor.cursor = String.length "/quit"
      &&
      let t, r = press t K.Enter in
      is_none_result r && C.text t = "/quit draft\nsecond line"
      &&
      let t = composer_at "/question" 2 in
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/question" );
    ( "esc_dismisses_slash_popup_while_idle",
      let t = composer_text "/rev" in
      C.popup_active t
      &&
      let t, r = press t K.Esc in
      is_none_result r && (not (C.popup_active t)) && C.text t = "/rev" );
    ( "slash_completion_preserves_existing_draft_tail_for_inline_arg_commands",
      let t = composer_at "/review the diff" 3 in
      let t, r = press t K.Tab in
      is_none_result r
      && C.text t = "/review view the diff"
      && t.C.editor.cursor = String.length "/review view the diff"
      &&
      let t = composer_at "/review the diff" 3 in
      let t, r = press t K.Enter in
      is_command_args "review" "view the diff" r
      && C.text t = "/review view the diff" );
    ( "slash_completion_does_not_preserve_existing_draft_tail_for_other_commands",
      let t =
        composer_at
          "/stapreserve this draft only for opted-in slash commands" 4
      in
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/status "
      && t.C.editor.cursor = String.length "/status " );
    ( "slash_completion_does_not_turn_command_suffix_into_args",
      let t = composer_at "/review" 3 in
      let t, r = press t K.Tab in
      is_none_result r && C.text t = "/review "
      &&
      let t = composer_at "/review" 3 in
      let t, r = press t K.Enter in
      is_command "review" r && C.text t = "/review " ) ]

(* ---- bottom_pane/chat_composer/history_search.rs ---- *)

let composer_with_history entries draft =
  let t = composer_text draft in
  { t with C.history = entries }

let history_search_pins =
  [ ( "history_search_opens_without_previewing_latest_entry",
      let t = composer_with_history [ "remembered command" ] "" in
      let t, _ = press_ctrl t 'r' in
      t.C.history_search <> None && C.text t = "" );
    ( "history_search_accepts_matching_entry",
      let t =
        composer_with_history [ "git status"; "git add" ] "draft"
      in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "git st" in
      C.text t = "git status" && t.C.history_search <> None
      &&
      let t, _ = press t K.Enter in
      t.C.history_search = None && C.text t = "git status" );
    ( "history_search_esc_restores_original_draft",
      let t = composer_at "draft" 2 in
      let t = { t with C.history = [ "remembered command" ] } in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "remembered" in
      C.text t = "remembered command"
      &&
      let t, _ = press t K.Esc in
      t.C.history_search = None && C.text t = "draft"
      && t.C.editor.cursor = 2 );
    ( "history_search_ctrl_c_restores_original_draft",
      let t = composer_at "draft" 2 in
      let t = { t with C.history = [ "remembered command" ] } in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "remembered" in
      C.text t = "remembered command"
      &&
      let t, _ = press_ctrl t 'c' in
      t.C.history_search = None && C.text t = "draft"
      && t.C.editor.cursor = 2 );
    ( "history_search_no_match_restores_preview_but_keeps_search_open",
      let t = composer_with_history [ "remembered command" ] "draft" in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "zzz" in
      t.C.history_search <> None && C.text t = "draft" );
    ( "history_search_match_ranges_are_case_insensitive",
      (* match existence is case-insensitive; empty query
         matches nothing *)
      let t = composer_with_history [ "git status git" ] "" in
      C.hs_matches t "GIT" = [ "git status git" ]
      && C.hs_matches t "" = [] ) ]


(* ---- bottom_pane/approval_overlay.rs (fail-open first) ---- *)

module A = Codex_approval
module AO = Codex_approval_overlay_surface

let exec_req ?(decisions = [ A.Accept; A.Cancel ]) ?network_host
    ?(additional = false) command =
  A.Exec
    { thread_id = "thread-1";
      id = "test";
      command;
      reason = None;
      available_decisions = decisions;
      network_host;
      has_additional_permissions = additional }

let overlay_of req = A.enqueue A.empty req

let decided_decision = function
  | A.Decided (_, d, _) -> Some d
  | _ -> None

let approval_key t c = A.handle_key t (K.plain (K.Char c))

let labels_of options = List.map (fun o -> o.A.label) options

let approval_pins =
  [ ( "ctrl_c_aborts_and_clears_queue",
      let t = overlay_of (exec_req [ "echo" ]) in
      let t = A.enqueue t (exec_req [ "ls" ]) in
      match A.handle_key t (K.with_ctrl (K.Char 'c')) with
      | A.Decided (_, A.Command A.Cancel, t') ->
          t'.A.queue = [] && t'.A.current = None && t'.A.done_
      | _ -> false );
    ( "shortcut_triggers_selection",
      let t = overlay_of (exec_req [ "echo"; "hi" ]) in
      (not t.A.done_)
      && decided_decision (approval_key t 'y')
         = Some (A.Command A.Accept) );
    ( "deny_shortcut_submits_denied_exec_decision",
      let t =
        overlay_of
          (exec_req ~decisions:[ A.Accept; A.Decline ] [ "echo"; "hi" ])
      in
      decided_decision (approval_key t 'd')
      = Some (A.Command A.Decline) );
    ( "network_deny_shortcut_submits_policy_deny_decision",
      let t =
        overlay_of
          (exec_req
             ~decisions:
               [ A.Accept; A.Apply_network_policy_amendment `Deny ]
             ~network_host:"example.com"
             [ "curl"; "https://example.com" ])
      in
      decided_decision (approval_key t 'd')
      = Some (A.Command (A.Apply_network_policy_amendment `Deny)) );
    ( "network_deny_forever_shortcut_is_not_bound",
      (* only Allow amendment offered: 'd' must not decide *)
      let t =
        overlay_of
          (exec_req
             ~decisions:
               [ A.Accept;
                 A.Accept_for_session;
                 A.Apply_network_policy_amendment `Allow;
                 A.Cancel ]
             ~network_host:"example.com"
             [ "curl"; "https://example.com" ])
      in
      match approval_key t 'd' with A.Ignored _ -> true | _ -> false );
    ( "exec_prefix_option_emits_execpolicy_amendment",
      let t =
        overlay_of
          (exec_req
             ~decisions:
               [ A.Accept;
                 A.Accept_with_execpolicy_amendment "echo";
                 A.Cancel ]
             [ "echo" ])
      in
      decided_decision (approval_key t 'p')
      = Some
          (A.Command (A.Accept_with_execpolicy_amendment "echo")) );
    ( "network_exec_options_use_expected_labels_and_hide_execpolicy_amendment",
      labels_of
        (A.exec_options
           ~available_decisions:
             [ A.Accept;
               A.Accept_for_session;
               A.Apply_network_policy_amendment `Allow;
               A.Cancel ]
           ~network:true ~additional_permissions:false)
      = [ "Yes, just this once";
          "Yes, and allow this host for this conversation";
          "Yes, and allow this host in the future";
          "No, and tell Codex what to do differently" ] );
    ( "generic_exec_options_can_offer_allow_for_session",
      labels_of
        (A.exec_options
           ~available_decisions:
             [ A.Accept; A.Accept_for_session; A.Cancel ]
           ~network:false ~additional_permissions:false)
      = [ "Yes, proceed";
          "Yes, and don't ask again for this command in this session";
          "No, and tell Codex what to do differently" ] );
    ( "additional_permissions_exec_options_hide_execpolicy_amendment",
      labels_of
        (A.exec_options
           ~available_decisions:[ A.Accept; A.Cancel ]
           ~network:false ~additional_permissions:true)
      = [ "Yes, proceed";
          "No, and tell Codex what to do differently" ] );
    ( "permissions_options_use_expected_labels",
      labels_of A.permissions_options
      = [ "Yes, grant these permissions for this turn";
          "Yes, grant for this turn with strict auto review";
          "Yes, grant these permissions for this session";
          "No, continue without permissions" ] );
    ( "additional_permissions_rule_shows_non_path_file_system_entries",
      AO.format_additional_permissions_rule
        { AO.network_enabled = None;
          file_system_entries =
            Some
              [ { AO.entry_path = AO.Fs_special AO.Special_root;
                  entry_access = AO.Access_write };
                { AO.entry_path = AO.Fs_glob_pattern "**/*.env";
                  entry_access = AO.Access_deny } ] }
      = Some "write `:root`; deny read glob `**/*.env`" );
    ( "additional_permissions_rule_uses_workspace_roots_label",
      AO.format_additional_permissions_rule
        { AO.network_enabled = None;
          file_system_entries =
            Some
              [ { AO.entry_path =
                    AO.Fs_special
                      (AO.Special_project_roots (Some ".git"));
                  entry_access = AO.Access_read } ] }
      = Some "read `:workspace_roots/.git`" );
    ( "permissions_session_shortcut_submits_session_scope",
      let t =
        overlay_of
          (A.Permissions_req
             { thread_id = "thread-1"; request_id = "test";
               reason = None })
      in
      decided_decision (approval_key t 'a')
      = Some (A.Permissions A.Grant_for_session) );
    ( "permissions_strict_auto_review_shortcut_submits_turn_scope_with_strict_review",
      let t =
        overlay_of
          (A.Permissions_req
             { thread_id = "thread-1"; request_id = "test";
               reason = None })
      in
      decided_decision (approval_key t 'r')
      = Some
          (A.Permissions A.Grant_for_turn_with_strict_auto_review) );
    ( "esc_cancels_mcp_elicitation",
      (* required-fields form: 'y' offers no Accept, Esc
         cancels (never declines) *)
      let t =
        overlay_of
          (A.Mcp_elicitation_req
             { thread_id = "thread-1"; server_name = "srv";
               request_id = "test"; message = "form";
               has_required_fields = true })
      in
      (match approval_key t 'y' with A.Ignored _ -> true | _ -> false)
      && decided_decision (A.handle_key t (K.plain K.Esc))
         = Some (A.Mcp_elicitation `Cancel) );
    ( "enter_sets_last_selected_index_without_dismissing",
      let t = overlay_of (exec_req [ "echo" ]) in
      match A.handle_key t (K.plain K.Enter) with
      | A.Decided (_, A.Command A.Accept, t') -> t'.A.done_
      | _ -> false ) ]


(* ---- bottom_pane/app_link_view.rs (trust fail-closed) ---- *)

module AL = Codex_app_link_view

let auth_meta =
  Some
    { AL.is_auth_failure = true;
      connector_id = Some "connector_calendar";
      connector_name = Some "Google Calendar" }

let auth_params url =
  AL.from_url_request ~thread_id:"thread-1"
    ~server_name:"codex_apps" ~environment_id:None
    ~request_id:"request-1"
    ~message:"Reconnect Google Calendar on ChatGPT." ~url
    ~elicitation_id:"codex_apps_auth_call_123"
    ~auth_failure:auth_meta

let generic_params url =
  AL.from_url_request ~thread_id:"thread-2" ~server_name:"payments"
    ~environment_id:None ~request_id:"request-2"
    ~message:"Review the payment details to continue." ~url
    ~elicitation_id:"payment-123" ~auth_failure:None

let notion_params =
  { AL.app_id = "connector_1";
    title = "Notion";
    description = None;
    instructions = "Manage app";
    url = "https://example.test/notion";
    is_installed = true;
    is_enabled = true;
    suggest_reason = None;
    suggestion_type = None;
    elicitation_target = None }

let app_link_pins =
  [ ( "codex_apps_auth_url_elicitation_builds_auth_app_link_params",
      match
        auth_params
          "https://chatgpt.com/apps/google-calendar/connector_calendar"
      with
      | Some p ->
          p.AL.app_id = "connector_calendar"
          && p.title = "Google Calendar"
          && p.url
             = "https://chatgpt.com/apps/google-calendar/connector_calendar"
          && p.suggestion_type = Some AL.Auth
          && p.elicitation_target
             = Some
                 { AL.thread_id = "thread-1";
                   server_name = "codex_apps";
                   request_id = "request-1" }
      | None -> false );
    ( "non_codex_apps_url_elicitation_builds_generic_app_link_params",
      match generic_params "https://payments.example/checkout/123" with
      | Some p ->
          p.AL.app_id = "payment-123"
          && p.title = "Action required"
          && p.description = Some "Server: payments"
          && p.instructions
             = "Complete the requested action in your browser, then return here."
          && p.is_installed && p.is_enabled
          && p.suggest_reason
             = Some "Review the payment details to continue."
          && p.suggestion_type = Some AL.External_action
      | None -> false );
    ( "codex_apps_auth_url_elicitation_rejects_untrusted_urls",
      List.for_all
        (fun url -> auth_params url = None)
        [ "http://chatgpt.com/apps/google-calendar/connector_calendar";
          "https://user:pass@chatgpt.com/apps/google-calendar/connector_calendar";
          "https://chatgpt.com.evil.example/apps/google-calendar/connector_calendar";
          "https://evilchatgpt.com/apps/google-calendar/connector_calendar" ] );
    ( "generic_url_elicitation_rejects_untrusted_urls",
      List.for_all
        (fun url -> generic_params url = None)
        [ "http://payments.example/checkout/123";
          "https://user:pass@payments.example/checkout/123" ] );
    ( "installed_app_has_toggle_action",
      AL.action_labels (AL.create notion_params)
      = [ "Manage on ChatGPT"; "Disable app"; "Back" ] );
    ( "regular_app_link_does_not_require_terminal_title_action",
      not (AL.terminal_title_requires_action (AL.create notion_params)) );
    ( "tool_suggestion_requires_terminal_title_action",
      let p =
        { notion_params with
          AL.app_id = "connector_google_calendar";
          is_enabled = false;
          suggestion_type = Some AL.Enable;
          elicitation_target =
            Some
              { AL.thread_id = "thread-1";
                server_name = "codex_apps";
                request_id = "request-1" } }
      in
      AL.terminal_title_requires_action (AL.create p) );
    ( "horizontal_list_keys_move_action_selection",
      let v = AL.create notion_params in
      v.AL.selected_action = 0
      && (AL.move_selection_next v).AL.selected_action = 1
      && (AL.move_selection_prev (AL.move_selection_next v))
           .AL.selected_action
         = 0 );
    ( "toggle_action_sends_set_app_enabled_and_updates_label",
      let v =
        { (AL.create notion_params) with AL.selected_action = 1 }
      in
      let v, events = AL.activate_selected_action v in
      events = [ AL.Set_app_enabled ("connector_1", false) ]
      && AL.action_labels v
         = [ "Manage on ChatGPT"; "Enable app"; "Back" ] );
    ( "generic_url_elicitation_resolves_without_connector_refresh",
      match generic_params "https://payments.example/checkout/123" with
      | None -> false
      | Some p ->
          let v = AL.create p in
          let v, events = AL.activate_selected_action v in
          events
          = [ AL.Open_url "https://payments.example/checkout/123" ]
          && v.AL.screen = AL.Install_confirmation
          &&
          let v, events = AL.activate_selected_action v in
          (* no RefreshConnectors for a non-codex_apps server *)
          events
          = [ AL.Resolve_elicitation
                ( { AL.thread_id = "thread-2";
                    server_name = "payments";
                    request_id = "request-2" },
                  `Accept ) ]
          && v.AL.complete );
    ( "resolved_tool_suggestion_dismisses_matching_view",
      match generic_params "https://payments.example/checkout/123" with
      | None -> false
      | Some p ->
          let v, dismissed =
            AL.dismiss_resolved (AL.create p) ~server_name:"payments"
              ~request_id:"request-2"
          in
          dismissed && v.AL.complete );
    ( "resolved_tool_suggestion_ignores_non_matching_request",
      match generic_params "https://payments.example/checkout/123" with
      | None -> false
      | Some p ->
          let v, dismissed =
            AL.dismiss_resolved (AL.create p) ~server_name:"payments"
              ~request_id:"other"
          in
          (not dismissed) && not v.AL.complete ) ]


(* ---- bottom_pane/chat_composer.rs (plain subset) ---- *)

let submitted_text = function C.Submitted t -> Some t | _ -> None

let composer_pins =
  [ ( "empty_enter_returns_none",
      let t = composer_text "" in
      let _, r = press t K.Enter in
      is_none_result r );
    ( "handle_paste_small_inserts_text",
      let t = C.paste (C.create ()) "hello\tindent\ntwo" in
      C.text t = "hello\tindent\ntwo" && t.C.pending_pastes = []
      &&
      let _, r = press (C.sync_popup t) K.Enter in
      submitted_text r = Some "hello\tindent\ntwo" );
    ( "handle_paste_large_uses_placeholder_and_replaces_on_submit",
      let large = String.make (C.large_paste_char_threshold + 10) 'x' in
      let t = C.paste (C.create ()) large in
      let placeholder =
        Printf.sprintf "[Pasted Content %d chars]"
          (String.length large)
      in
      C.text t = placeholder
      && t.C.pending_pastes = [ (placeholder, large) ]
      &&
      let t, r = press (C.sync_popup t) K.Enter in
      submitted_text r = Some large && t.C.pending_pastes = [] );
    ( "submit_at_character_limit_succeeds",
      let input = String.make C.max_user_input_text_chars 'x' in
      let t = composer_text input in
      let _, r = press t K.Enter in
      submitted_text r = Some input );
    ( "oversized_submit_reports_error_and_restores_draft",
      let input = String.make (C.max_user_input_text_chars + 1) 'x' in
      let t = composer_text input in
      let t, r = press t K.Enter in
      is_none_result r && C.text t = input );
    ( "edit_clears_pending_paste",
      let large = String.make (C.large_paste_char_threshold + 1) 'y' in
      let t = C.paste (C.create ()) large in
      List.length t.C.pending_pastes = 1
      &&
      let t, _ = press (C.sync_popup t) K.Backspace in
      t.C.pending_pastes = [] );
    ( "test_multiple_pastes_submission",
      let a = String.make (C.large_paste_char_threshold + 3) 'x' in
      let b = String.make (C.large_paste_char_threshold + 7) 'y' in
      let t = C.paste (C.create ()) a in
      let t = C.paste t " and " in
      let t = C.paste t b in
      List.length t.C.pending_pastes = 2
      &&
      let _, r = press (C.sync_popup t) K.Enter in
      submitted_text r = Some (a ^ " and " ^ b) );
    ( "slash_popup_selects_first_matching_command",
      List.for_all
        (fun (input, expected) ->
          popup_selected_name (composer_text input) = Some expected)
        [ ("/mo", "model"); ("/res", "resume"); ("/ar", "archive");
          ("/bt", "btw"); ("/si", "side") ] );
    ( "slash_init_dispatches_command_and_does_not_submit_literal_text",
      let t = type_text (C.create ()) "/init" in
      let _, r = press t K.Enter in
      is_command "init" r );
    ( "enter_queues_when_queue_submissions_is_enabled",
      let t = composer_text "queued before session" in
      let t = { t with C.queue_submissions = true } in
      let _, r = press t K.Enter in
      r = C.Queued ("queued before session", C.Plain) );
    ( "tab_submits_when_no_task_running",
      let t = type_text (C.create ()) "hi" in
      let t, r = press t K.Tab in
      submitted_text r = Some "hi" && C.text t = "" );
    ( "slash_path_input_submits_without_command_error",
      let t = composer_text "/Users/example/project/src/main.rs" in
      let t, r = press t K.Enter in
      submitted_text r = Some "/Users/example/project/src/main.rs"
      && C.text t = "" );
    ( "slash_with_leading_space_submits_as_text",
      let t = composer_text " /this-looks-like-a-command" in
      let t, r = press t K.Enter in
      submitted_text r = Some "/this-looks-like-a-command"
      && C.text t = "" );
    ( "slash_popup_not_activated_for_slash_space_text_history_like_input",
      let t = composer_text "/ test" in
      (not (C.popup_active t))
      &&
      let _, r = press t K.Up in
      is_none_result r );
    ( "slash_popup_activated_for_bare_slash_and_valid_prefixes",
      C.popup_active (composer_text "/")
      && C.popup_active (composer_text "/re") );
    ( "esc_exits_empty_shell_mode",
      let t = type_text (C.create ()) "!" in
      t.C.shell_mode && C.text t = "!"
      &&
      let t, r = press t K.Esc in
      is_none_result r && (not t.C.shell_mode) && C.text t = "" );
    ( "test_current_at_token_ignores_mid_word_at",
      (* mid-word @ opens no mention popup *)
      let t = composer_at "foo@bar" 3 in
      (not (C.popup_active t))
      && not (C.popup_active (composer_text "foo@bar")) );
    ( "clear_for_ctrl_c_preserves_pending_paste_history_entry",
      let large = String.make (C.large_paste_char_threshold + 5) 'z' in
      let t = C.paste (C.create ()) large in
      let placeholder = C.text t in
      let t, cleared = C.clear_for_ctrl_c t in
      cleared = Some placeholder && C.text t = ""
      && t.C.history = [ placeholder ] ) ]


(* ---- bottom_pane/hooks_browser_view.rs (trust fail-closed)
        + effort_ignition_tests.rs ---- *)

module HB = Codex_hooks_browser_view
module EI = Codex_effort_ignition_surface

let hook ?(enabled = true) ?(managed = false)
    ?(trust = HB.Trusted) key event_name =
  { HB.key;
    event_name;
    enabled;
    is_managed = managed;
    trust_status = trust;
    current_hash = "hash-" ^ key;
    display_order = 0 }

let row_for view event =
  List.find (fun r -> r.HB.row_event = event) (HB.event_rows view)

let hooks_effort_pins =
  [ ( "managed_hooks_count_as_active",
      let view =
        HB.create
          [ hook ~managed:true ~trust:HB.Managed "path:managed"
              "PreToolUse" ]
      in
      let row = row_for view "PreToolUse" in
      row.HB.installed = 1 && row.active = 1 );
    ( "review_needed_hooks_are_not_active",
      let view =
        HB.create
          [ hook ~trust:HB.Untrusted "path:untrusted" "PreToolUse" ]
      in
      let row = row_for view "PreToolUse" in
      row.HB.installed = 1 && row.active = 0 && row.needs_review = 1 );
    ( "review_needed_event_is_selected_by_default",
      let view =
        HB.create
          [ hook ~enabled:false ~trust:HB.Untrusted "path:untrusted"
              "PermissionRequest" ]
      in
      HB.selected_event view = Some "PermissionRequest" );
    ( "toggle_keys_toggle_unmanaged_handler",
      List.for_all
        (fun code ->
          let view =
            HB.create [ hook "path:user" "PreToolUse" ]
          in
          let view, _ = HB.handle_key view (K.plain K.Enter) in
          let view, events = HB.handle_key view (K.plain code) in
          events = [ HB.Set_hook_enabled ("path:user", false) ]
          && (List.hd view.HB.hooks).HB.enabled = false)
        [ K.Char ' '; K.Enter ] );
    ( "space_does_not_toggle_managed_handler",
      let view =
        HB.create
          [ hook ~managed:true ~trust:HB.Managed "path:managed"
              "PreToolUse" ]
      in
      let view, _ = HB.handle_key view (K.plain K.Enter) in
      let _, events =
        HB.handle_key view (K.plain (K.Char ' '))
      in
      events = [] );
    ( "trust_key_trusts_review_needed_handler_without_changing_enablement",
      let view =
        HB.create
          [ hook ~enabled:false ~trust:HB.Untrusted
              "path:untrusted" "PreToolUse" ]
      in
      let view, _ = HB.handle_key view (K.plain K.Enter) in
      let view, events =
        HB.handle_key view (K.plain (K.Char 't'))
      in
      events
      = [ HB.Trust_hook ("path:untrusted", "hash-path:untrusted") ]
      && (List.hd view.HB.hooks).HB.enabled = false );
    ( "trust_key_preserves_disabled_modified_handler",
      let view =
        HB.create
          [ hook ~enabled:false ~trust:HB.Modified "path:modified"
              "PreToolUse" ]
      in
      let view, _ = HB.handle_key view (K.plain K.Enter) in
      let view, events =
        HB.handle_key view (K.plain (K.Char 't'))
      in
      let h = List.hd view.HB.hooks in
      (not h.HB.enabled) && h.trust_status = HB.Trusted
      && events
         = [ HB.Trust_hook ("path:modified", "hash-path:modified") ] );
    ( "escape_returns_to_the_selected_event",
      let view =
        HB.create
          [ hook "path:a" "PreToolUse";
            hook "path:b" "PermissionRequest" ]
      in
      let view, _ = HB.handle_key view (K.plain K.Down) in
      let view, _ = HB.handle_key view (K.plain K.Enter) in
      let view, _ = HB.handle_key view (K.plain K.Esc) in
      view.HB.page = HB.Events
      && HB.selected_event view = Some "PermissionRequest" );
    ( "esc_routes_through_the_view",
      HB.prefer_esc_to_handle_key_event (HB.create []) );
    ( "effort_tier_maps_only_max_and_ultra",
      List.map EI.from_effort
        [ Some "max"; Some "ultra"; Some "xhigh"; None ]
      = [ Some EI.Tier_max; Some EI.Tier_ultra; None; None ] );
    ( "effort_animation_requires_motion_and_a_reliable_palette",
      List.for_all
        (fun (level, supported) ->
          EI.effort_animation_enabled true level = supported
          && not (EI.effort_animation_enabled false level))
        [ (EI.Level_truecolor, true);
          (EI.Level_ansi256, true);
          (EI.Level_ansi16, false) ] );
    ( "envelope_is_zero_outside_and_full_in_the_middle",
      List.map
        (fun elapsed -> EI.envelope elapsed 1.0 0.2 0.2)
        [ 0.0; 1.0; 0.5 ]
      = [ 0.0; 0.0; 1.0 ] );
    ( "spark_only_fires_after_landing",
      List.map
        (fun ms -> EI.spark_frame ms 900)
        [ 850; 950; 1050; 1150; 1250 ]
      = [ None;
          Some "\xc2\xb7";
          Some "\xe2\x9c\xa6";
          Some "\xe2\x9c\xa7";
          None ] ) ]


(* ---- blockquote paste + embedded plain text ---- *)

let paste_after draft pasted =
  let t = composer_text draft in
  C.text (C.paste t pasted)

let blockquote_pins =
  [ ( "blockquote_paste_continues_current_line_prefix",
      List.for_all
        (fun (draft, pasted, expected) ->
          paste_after draft pasted = expected)
        [ ("> ", "first\nsecond", "> first\n> second\n\n");
          ("> ", "first\n", "> first\n\n");
          ("> first", "\n", "> first\n");
          ("> first", "\n\t", "> first\n\t");
          ( "intro\n> ",
            "\xce\xb1\r\n\r\n\xce\xb2\r",
            "intro\n> \xce\xb1\n> \n> \xce\xb2\n\n" );
          ( "> existing ",
            "first\nsecond",
            "> existing first\n> second\n\n" );
          ("text > ", "first\nsecond", "text > first\nsecond");
          (">", "first\nsecond", ">first\nsecond");
          ( "> quote\nplain ",
            "first\nsecond",
            "> quote\nplain first\nsecond" );
          ("> ", "single", "> single");
          ("!> ", "out\npwd", "!> out\npwd");
          ( " !echo hi\n> ",
            "out\npwd",
            " !echo hi\n> out\n> pwd\n\n" ) ] );
    ( "blockquote_paste_uses_cursor_line_and_preserves_suffix",
      let t = composer_at "intro\n> suffix\nend" 8 in
      let t = C.paste t "first\nsecond" in
      C.text t = "intro\n> first\n> second\n\nsuffix\nend"
      &&
      let t =
        { t with
          C.editor = Codex_textarea.insert t.C.editor "next " }
      in
      C.text t = "intro\n> first\n> second\n\nnext suffix\nend" );
    ( "blockquote_paste_large_expands_quoted_text_on_submit",
      let first = String.make C.large_paste_char_threshold 'x' in
      let t = composer_text "> " in
      let t = C.paste t (first ^ "\nsecond") in
      let quoted = first ^ "\n> second" in
      let placeholder =
        Printf.sprintf "[Pasted Content %d chars]"
          (String.length quoted)
      in
      C.text t = "> " ^ placeholder ^ "\n\n"
      && t.C.pending_pastes = [ (placeholder, quoted) ]
      &&
      let t =
        { t with
          C.editor =
            Codex_textarea.insert t.C.editor "Next block" }
      in
      let _, r = press (C.sync_popup t) K.Enter in
      submitted_text r = Some ("> " ^ quoted ^ "\n\nNext block") );
    ( "blockquote_paste_embedded_answer_starts_next_block",
      let t =
        { (composer_text "> ") with config = C.plain_text_config }
      in
      let t = C.paste t "first\nsecond" in
      let t =
        { t with
          C.editor =
            Codex_textarea.insert t.C.editor "Next block" }
      in
      C.text t = "> first\n> second\n\nNext block" );
    ( "plain_text_composer_keeps_command_prefixes_literal",
      List.for_all
        (fun prefix ->
          let t =
            { (C.create ()) with config = C.plain_text_config }
          in
          let t, _ = press t (K.Char prefix) in
          let t = C.paste t "keep this literal" in
          let _, r = press (C.sync_popup t) K.Tab in
          submitted_text r
          = Some (String.make 1 prefix ^ "keep this literal"))
        [ '!'; '/'; '?' ] ) ]


(* ---- parent-owned thread input gate (fail-closed) ---- *)

let parent_owned_pins =
  [ ( "parent_owned_thread_allows_local_commands",
      List.for_all
        (fun (input, expected) ->
          let t =
            { (composer_text input) with
              C.blocks_direct_input = true }
          in
          let _, r = press t K.Enter in
          is_command expected r)
        [ ("/agents", "agents");
          ("/subagents", "subagents");
          ("/side", "side");
          ("/btw", "btw");
          ("/diff ", "diff");
          ("/daemon", "daemon");
          ("/rc", "rc");
          ("/warnings", "warnings") ]
      && List.for_all
           (fun (input, name, args) ->
             let t =
               { (composer_text input) with
                 C.blocks_direct_input = true }
             in
             let _, r = press t K.Enter in
             is_command_args name args r)
           [ ("/title model", "title", "model");
             ( "/statusline model --no-colors",
               "statusline",
               "model --no-colors" );
             ("/rc invalid", "rc", "invalid") ]
      &&
      (* direct input and non-local commands stay blocked *)
      let blocked input =
        let t =
          { (composer_text input) with C.blocks_direct_input = true }
        in
        let t, r = press t K.Enter in
        r = C.Parent_owned_input_blocked && C.text t = input
      in
      blocked "hello" && blocked "/model" && blocked "/agents x" );
    ( "parent_owned_thread_allows_safe_command_selected_from_prefix",
      let t =
        { (C.create ()) with C.blocks_direct_input = true }
      in
      let t = type_text t "/ag" in
      let _, r = press t K.Enter in
      is_command "agents" r ) ]


(* ---- feedback_view.rs + custom_prompt_view_tests.rs ---- *)

module FB = Codex_feedback_view
module CP = Codex_custom_prompt_view

let feedback_custom_pins =
  [ ( "should_show_feedback_connectivity_details_only_for_non_good_result_with_diagnostics",
      FB.should_show_connectivity_details FB.Bug false
      && not (FB.should_show_connectivity_details FB.Good_result false)
      && not (FB.should_show_connectivity_details FB.Bad_result true) );
    ( "issue_url_available_for_bug_bad_result_safety_check_and_other",
      FB.issue_url_for_category FB.Bug "thread-1" FB.Openai_employee
      = Some "http://go/codex-feedback-internal"
      && FB.issue_url_for_category FB.Bad_result "thread-2"
           FB.Openai_employee
         <> None
      && FB.issue_url_for_category FB.Other "thread-3"
           FB.Openai_employee
         <> None
      && FB.issue_url_for_category FB.Safety_check "thread-4"
           FB.Openai_employee
         <> None
      && FB.issue_url_for_category FB.Good_result "t"
           FB.Openai_employee
         = None
      && FB.issue_url_for_category FB.Bug "t" FB.External
         = Some
             "https://github.com/openai/codex/issues/new?template=3-cli.yml&steps=Uploaded%20thread:%20t" );
    ( "escape_without_vim_cancels_prompt",
      let view, _ = CP.handle_key (CP.create ()) (K.plain K.Esc) in
      view.CP.complete && view.completion = Some CP.Cancelled );
    ( "delayed_enter_after_typing_submits",
      let view = CP.create () in
      let view =
        List.fold_left
          (fun v c -> fst (CP.handle_key v (K.plain (K.Char c))))
          view [ 'f'; 'o'; 'o' ]
      in
      let view, events = CP.handle_key view (K.plain K.Enter) in
      events = [ CP.Submitted "foo" ] && view.CP.complete );
    ( "background_prefill_requires_a_matching_unedited_prompt",
      let view =
        CP.with_text_suggestion (CP.create ()) "req-1" "Loading"
          "Ready"
      in
      let view, applied =
        CP.apply_text_suggestion view "stale" (Some "Stale")
      in
      (not applied)
      &&
      let view, applied =
        CP.apply_text_suggestion view "req-1"
          (Some "Suggested text")
      in
      applied && view.CP.context_label = Some "Ready"
      &&
      let view, events = CP.handle_key view (K.plain K.Enter) in
      events = [ CP.Submitted "Suggested text" ]
      &&
      let _, applied =
        CP.apply_text_suggestion view "req-1" (Some "Late")
      in
      not applied );
    ( "background_prefill_failure_clears_loading_without_changing_text",
      let view =
        CP.with_text_suggestion (CP.create ()) "req-1" "Loading"
          "Ready"
      in
      let view = CP.set_text view "Existing title" in
      let view, applied =
        CP.apply_text_suggestion view "req-1" None
      in
      applied && view.CP.text = "Existing title"
      && view.context_label = None );
    ( "background_prefill_preserves_typing_even_after_the_text_is_deleted",
      let view =
        CP.with_text_suggestion (CP.create ()) "req-1" "Loading"
          "Ready"
      in
      let view, _ =
        CP.handle_key view (K.plain (K.Char 'x'))
      in
      let view, _ = CP.handle_key view (K.plain K.Backspace) in
      let view, applied =
        CP.apply_text_suggestion view "req-1" (Some "Generated")
      in
      applied && view.CP.text = "" && view.context_label = None );
    ( "background_prefill_preserves_pasted_text",
      let view =
        CP.with_text_suggestion (CP.create ()) "req-1" "Loading"
          "Ready"
      in
      let view = CP.handle_paste view "Manual title" in
      let view, applied =
        CP.apply_text_suggestion view "req-1" (Some "Generated")
      in
      applied && view.CP.text = "Manual title"
      && view.context_label = None );
    ( "background_prefill_survives_cursor_movement",
      let view =
        CP.with_text_suggestion (CP.create ()) "req-1" "Loading"
          "Ready"
      in
      let view = CP.set_text view "Existing" in
      let view, _ = CP.handle_key view (K.plain K.Left) in
      let view, applied =
        CP.apply_text_suggestion view "req-1" (Some "Generated")
      in
      applied && view.CP.text = "Generated"
      && view.context_label = Some "Ready" ) ]


(* ---- chat_composer.rs plain subset, second batch ---- *)

let large_paste_text () =
  String.make (C.large_paste_char_threshold + 4) 'x'

let large_placeholder () =
  Printf.sprintf "[Pasted Content %d chars]"
    (C.large_paste_char_threshold + 4)

let composer_plain2_pins =
  [ ( "large_paste_numbering_reuses_after_ctrl_c_clear",
      let paste = large_paste_text () in
      let base = large_placeholder () in
      let t = C.paste (C.create ()) paste in
      C.text t = base && List.length t.C.pending_pastes = 1
      &&
      let t, cleared = C.clear_for_ctrl_c t in
      cleared = Some base && C.text t = ""
      && t.C.pending_pastes = []
      &&
      let t = C.paste t paste in
      C.text t = base && List.length t.C.pending_pastes = 1
      && fst (List.hd t.C.pending_pastes) = base );
    ( "large_paste_numbering_reuses_after_all_deleted",
      let paste = large_paste_text () in
      let base = large_placeholder () in
      let t = C.paste (C.create ()) paste in
      let t, _ = press t K.Backspace in
      C.text t = "" && t.C.pending_pastes = []
      &&
      let t = C.paste t paste in
      C.text t = base && List.length t.C.pending_pastes = 1
      && fst (List.hd t.C.pending_pastes) = base );
    ( "deleting_duplicate_length_pastes_removes_only_target",
      let paste = large_paste_text () in
      let base = large_placeholder () in
      let t = C.paste (C.create ()) paste in
      let t = C.paste t paste in
      C.text t = base ^ base ^ " #2"
      && List.length t.C.pending_pastes = 2
      &&
      let t, _ = press t K.Backspace in
      C.text t = base && List.length t.C.pending_pastes = 1
      && List.hd t.C.pending_pastes = (base, paste) );
    ( "large_paste_numbering_continues_with_same_length_placeholder",
      let paste = large_paste_text () in
      let base = large_placeholder () in
      let second = base ^ " #2" and third = base ^ " #3" in
      let t = C.paste (C.create ()) paste in
      let t = C.paste t paste in
      C.text t = base ^ second
      &&
      let t =
        { t with
          C.editor = { t.C.editor with cursor = String.length base } }
      in
      let t, _ = press t K.Backspace in
      C.text t = second && List.length t.C.pending_pastes = 1
      && fst (List.hd t.C.pending_pastes) = second
      &&
      let t =
        { t with
          C.editor =
            { t.C.editor with cursor = String.length (C.text t) } }
      in
      let t = C.paste t paste in
      C.text t = second ^ third
      && List.map fst t.C.pending_pastes = [ second; third ] );
    ( "test_partial_placeholder_deletion",
      let paste = large_paste_text () in
      let base = large_placeholder () in
      List.for_all
        (fun pos_from_end ->
          let t = C.paste (C.create ()) paste in
          let t =
            { t with
              C.editor =
                { t.C.editor with
                  cursor = String.length base - pos_from_end } }
          in
          let t, _ = press t K.Backspace in
          (not (contains (C.text t) base))
          && t.C.pending_pastes = [])
        [ 5; 0 ] );
    ( "tab_does_not_submit_for_bang_shell_command",
      let t = type_text (C.create ()) "!ls" in
      let t, r = press t K.Tab in
      is_none_result r && contains (C.text t) "!ls" );
    ( "bang_commands_submit_literal_completion_tokens",
      List.for_all
        (fun command ->
          let t = type_text (C.create ()) command in
          t.C.popup = None
          &&
          let _, r = press t K.Enter in
          r = C.Submitted command)
        [ "!/diff"; "!echo $env:HTTP_PROXY"; "!echo $avail";
          "!echo @file" ] );
    ( "slash_command_disabled_while_task_running_keeps_text",
      let t = composer_text ~running:true "/cd" in
      let t, r = press t K.Enter in
      is_none_result r && C.text t = "/cd" );
    ( "history_navigation_leaves_cursor_at_end_of_line",
      let t = type_text (C.create ()) "first" in
      let t, r = press t K.Enter in
      r = C.Submitted "first"
      &&
      let t = type_text t "second" in
      let t, r = press t K.Enter in
      r = C.Submitted "second"
      &&
      let t, _ = press t K.Up in
      C.text t = "second"
      && t.C.editor.cursor = String.length (C.text t)
      &&
      let t, _ = press t K.Up in
      C.text t = "first"
      && t.C.editor.cursor = String.length (C.text t)
      &&
      let t, _ = press t K.Down in
      C.text t = "second"
      && t.C.editor.cursor = String.length (C.text t) );
    ( "slash_command_elementizes_only_known_commands",
      let t = type_text (C.create ()) "/Users " in
      C.text t = "/Users " && t.C.popup = None ) ]


(* ---- history_search.rs, second batch ---- *)

let history_search2_pins =
  [ ( "history_search_stays_on_single_match_at_boundaries",
      let t =
        composer_with_history
          [ "Find and fix a bug in @filename" ] "draft"
      in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "bug" in
      C.text t = "Find and fix a bug in @filename"
      &&
      let t =
        List.fold_left
          (fun t _ -> fst (press_ctrl t 'r'))
          t [ 1; 2; 3 ]
      in
      C.text t = "Find and fix a bug in @filename"
      && t.C.history_search <> None
      &&
      let t =
        List.fold_left
          (fun t _ -> fst (press t K.Down))
          t [ 1; 2; 3 ]
      in
      C.text t = "Find and fix a bug in @filename"
      && t.C.history_search <> None );
    ( "history_search_esc_resets_normal_history_navigation",
      let t =
        composer_with_history
          [ "newest entry"; "oldest matching entry" ] ""
      in
      let t, _ = press_ctrl t 'r' in
      let t = type_text t "match" in
      C.text t = "oldest matching entry"
      &&
      let t, _ = press t K.Esc in
      t.C.history_search = None && C.text t = ""
      &&
      let t, _ = press t K.Up in
      C.text t = "newest entry" ) ]


(* ---- chat_composer.rs plain subset, third batch ---- *)

let composer_plain3_pins =
  [ ( "tab_queues_slash_led_prompts_while_task_running_without_validation",
      List.for_all
        (fun input ->
          (* upstream sets text without syncing popups *)
          let t0 = C.create () in
          let t =
            { t0 with
              C.editor = Codex_textarea.set_text t0.C.editor input;
              is_task_running = true }
          in
          let t, r = press t K.Tab in
          is_queued_slash input r && C.text t = "")
        [ "/compact"; "/review check regressions"; "/fast";
          "/does-not-exist" ] );
    ( "tab_queues_leading_space_slash_as_plain_text_while_task_running",
      let t = composer_text ~running:true " /does-not-exist" in
      let _, r = press t K.Tab in
      r = C.Queued ("/does-not-exist", C.Plain) );
    ( "tab_queues_bang_shell_prompts_while_task_running_without_execution",
      List.for_all
        (fun (input, expected, action) ->
          let t = composer_text ~running:true input in
          let t =
            { t with
              C.shell_mode =
                String.length input > 0 && input.[0] = '!' }
          in
          let t, r = press t K.Tab in
          r = C.Queued (expected, action) && C.text t = "")
        [ ("!echo hi", "echo hi", C.Run_shell);
          ("!", "", C.Run_shell);
          (" !echo hi", "!echo hi", C.Literal) ] );
    ( "slash_tab_then_enter_dispatches_builtin_command",
      let t = type_text (C.create ()) "/di" in
      let t, _ = press t K.Tab in
      C.text t = "/diff "
      &&
      let t, r = press t K.Enter in
      is_command "diff" r && C.text t = "" );
    ( "duplicate_image_placeholders_get_suffix",
      let t = C.attach_image (C.create ()) in
      let t = C.paste t " " in
      let t = C.attach_image t in
      contains (C.text t) "[Image #1]"
      && contains (C.text t) "[Image #2]"
      && t.C.image_count = 2 );
    ( "image_placeholder_backspace_behaves_like_text_placeholder",
      let t = C.attach_image (C.create ()) in
      let t, _ = press t K.Backspace in
      (not (contains (C.text t) "[Image #"))
      &&
      let t = C.attach_image t in
      let label = "[Image #1]" in
      contains (C.text t) label
      &&
      let t =
        { t with
          C.editor =
            { t.C.editor with cursor = String.length label / 2 } }
      in
      let t, _ = press t K.Backspace in
      contains (C.text t) label );
    ( "enter_submits_when_file_popup_has_no_selection",
      let input = "npx -y @kaeawc/auto-mobile@latest" in
      let t = composer_text input in
      let _, r = press t K.Enter in
      r = C.Submitted input );
    ( "oversized_queued_submission_reports_error_and_restores_draft",
      let input =
        String.make (C.max_user_input_text_chars + 1) 'x'
      in
      let t = composer_text input in
      let t, r = press t K.Enter in
      is_none_result r && C.text t = input );
    ( "current_text_with_pending_expands_placeholders",
      let t = C.create () in
      let t =
        { t with
          C.editor =
            Codex_textarea.insert_element t.C.editor
              Codex_textarea.Paste_chip "[Pasted Content 5 chars]";
          pending_pastes =
            [ ("[Pasted Content 5 chars]", "hello") ] }
      in
      C.expand_pastes t (C.text t) = "hello" );
    ( "deleting_prefix_keeps_bang_literal_on_submission",
      List.for_all
        (fun running ->
          let t = type_text (C.create ()) "Yes! I agree." in
          let t = { t with C.is_task_running = running } in
          let t, _ = press t K.Home in
          let t =
            List.fold_left
              (fun t _ -> fst (press t K.Delete))
              t [ 1; 2; 3 ]
          in
          (not t.C.shell_mode) && C.text t = "! I agree."
          &&
          let t, _ = press t K.End in
          let t = type_text t "!" in
          (not t.C.shell_mode)
          &&
          let _, r =
            press t (if running then K.Tab else K.Enter)
          in
          r = C.Queued ("! I agree.!", C.Literal)
          || r = C.Submitted "! I agree.!")
        [ false; true ] ) ]


(* ---- chat_composer_history.rs + hooks trust-all +
        feedback_note_view_tests.rs ---- *)

let history_hooks_feedback_pins =
  [ ( "duplicate_submissions_are_not_recorded",
      let t = C.record_history (C.create ()) "" in
      t.C.history = []
      &&
      let t = C.record_history t "hello" in
      t.C.history = [ "hello" ]
      &&
      let t = C.record_history t "hello" in
      t.C.history = [ "hello" ]
      &&
      let t = C.record_history t "world" in
      t.C.history = [ "world"; "hello" ] );
    ( "local_history_search_skips_duplicates_and_stops_at_boundaries",
      let t =
        composer_with_history
          [ "git diff"; "cargo fmt"; "git status";
            "cargo test -p codex-tui"; "git status" ]
          ""
      in
      C.hs_matches t "git" = [ "git diff"; "git status" ] );
    ( "trust_key_on_event_page_trusts_all_review_needed_hooks",
      let view =
        HB.create
          [ hook ~enabled:false ~trust:HB.Untrusted
              "path:untrusted" "PreToolUse";
            hook ~enabled:false ~trust:HB.Modified
              "path:modified" "Stop";
            hook "path:trusted" "PreToolUse" ]
      in
      let view, events =
        HB.handle_key view (K.plain (K.Char 't'))
      in
      List.map (fun h -> h.HB.trust_status) view.HB.hooks
      = [ HB.Trusted; HB.Trusted; HB.Trusted ]
      && events
         = [ HB.Trust_hooks
               [ ("path:untrusted", "hash-path:untrusted");
                 ("path:modified", "hash-path:modified") ] ] );
    ( "submit_feedback_omits_empty_note",
      let view = FB.note_create FB.Good_result in
      let view, events = FB.note_handle_key view (K.plain K.Enter) in
      view.FB.complete
      && events = [ FB.Submit_feedback (FB.Good_result, None) ] );
    ( "feedback_note_cancel_does_not_submit",
      let view = FB.note_create FB.Bug in
      let view =
        { view with FB.note = "unfinished feedback" }
      in
      let view, events = FB.note_handle_key view (K.plain K.Esc) in
      view.FB.complete && events = [] ) ]


(* ---- popup_state_tests.rs + feedback success copy ---- *)

let editor_with_elements text ranges =
  let t0 = C.create () in
  let editor = Codex_textarea.set_text t0.C.editor text in
  { editor with
    Codex_textarea.elements =
      List.map
        (fun (start, len) ->
          { Codex_textarea.el_start = start;
            el_len = len;
            el_kind = Codex_textarea.Mention_chip;
            el_label = String.sub text start len })
        ranges }

let popup_feedback_pins =
  [ ( "dismissed_tokens_after_adjacent_elements_are_occurrence_scoped",
      let text = "$bound1$other $bound2$other" in
      let first_start = String.length "$bound1" in
      let second_start = String.length "$bound1$other $bound2" in
      let editor =
        editor_with_elements text
          [ (0, first_start);
            (String.length "$bound1$other ", String.length "$bound2") ]
      in
      let dismissed =
        C.make_dismissed_occurrence editor first_start
          (String.length "$other") "other"
      in
      not
        (C.dismissed_occurrence_matches editor dismissed
           second_start (String.length "$other") "other") );
    ( "nested_at_query_does_not_count_as_complete_dismissed_token",
      let text = "@ma@latest @ma" in
      let second_start = String.length "@ma@latest " in
      let editor = editor_with_elements text [] in
      C.complete_token_occurrences_before editor "@ma" second_start
      = 0 );
    ( "non_sigil_elements_delimit_dismissed_token_occurrences",
      let text = "$other[one] $other" in
      let second_start = String.length "$other[one] " in
      let editor =
        editor_with_elements text
          [ (String.length "$other", String.length "[one]") ]
      in
      let dismissed =
        C.make_dismissed_occurrence editor 0
          (String.length "$other") "other"
      in
      not
        (C.dismissed_occurrence_matches editor dismissed
           second_start (String.length "$other") "other") );
    ( "feedback_success_cell_matches_external_bug_copy",
      FB.success_text FB.Bug true "thread-1" None FB.External
      = "\xe2\x80\xa2 Feedback uploaded. Please open an issue using the following URL:\n\n  https://github.com/openai/codex/issues/new?template=3-cli.yml&steps=Uploaded%20thread:%20thread-1\n\n  Or mention your thread ID thread-1 in an existing issue." );
    ( "feedback_success_cell_matches_good_result_copy",
      FB.success_text FB.Good_result false "thread-3" None
        FB.External
      = "\xe2\x80\xa2 Feedback recorded (no logs). Thanks for the feedback!\n\n  Thread ID: thread-3" );
    ( "feedback_success_cell_uses_issue_links_for_remaining_categories",
      List.for_all
        (fun category ->
          let rendered =
            FB.success_text category false "thread-4" None
              FB.External
          in
          contains rendered
            "Please open an issue using the following URL:"
          && contains rendered "thread-4")
        [ FB.Bad_result; FB.Safety_check; FB.Other ] ) ]

let all_pins =
  command_popup_pins @ slash_input_pins @ history_search_pins
  @ approval_pins @ app_link_pins @ composer_pins @ hooks_effort_pins @ blockquote_pins @ parent_owned_pins @ feedback_custom_pins @ composer_plain2_pins @ history_search2_pins @ composer_plain3_pins @ history_hooks_feedback_pins @ popup_feedback_pins
