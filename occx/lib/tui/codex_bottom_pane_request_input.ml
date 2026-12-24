(* Bottom pane long tail (T7 stub-clearing, 2026-12-23 night).
   Upstream: codex-rs/tui/bottom_pane/request_user_input/mod.rs
   bottom_pane/mcp_server_elicitation.rs
   bottom_pane/app_link_view.rs, bottom_pane/hooks_browser_view.rs
   bottom_pane/chat_composer/history_search.rs
   bottom_pane/chat_composer/slash_input.rs
   bottom_pane/textarea/vim_commands.rs
   bottom_pane/request_user_input/render.rs
   bottom_pane/feedback_view.rs, bottom_pane/shortcut_overlay.rs
   bottom_pane/skills_toggle_view.rs
   bottom_pane/chat_composer/footer_state.rs
   bottom_pane/pending_input_preview.rs
   bottom_pane/feedback_note_view.rs
   bottom_pane/memories_settings_view.rs
   bottom_pane/experimental_features_view.rs
   bottom_pane/slash_commands.rs
   bottom_pane/chat_composer/paste_input.rs at 52baeae.
   Per file: module doc, constants, enum variants (state
   machines), struct fields, function order (event-handling
   order), match-arm order (dispatch order), AppEvent/KeyCode
   references in first-use order, and UI wording verbatim.
   Deep wiring (async providers, app-server calls, ratatui
   Buffer painting) remains pending; rendering text/order
   transcribed here, painting delegated at wiring.
   ococ reuse (CONTRACT section 6, no dune dep): mini/
   mini_live scrollback+footer+loop, tui_notty paint/events,
   tui_input editor kernel, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject interaction. Codex-surface
   semantics/wording below transcribed new per lion
   criterion. *)

let index_of x xs =
  let rec go i = function
    | [] -> None
    | y :: _ when y = x -> Some i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 xs

let lookup key pairs =
  try Some (List.assoc key pairs) with Not_found -> None

(* ---- bottom_pane/request_user_input/mod.rs (3998 upstream lines) ---- *)
(* Request-user-input overlay state machine.  Core behaviors: - Each  *)
(* question can be answered by selecting one option and/or providing  *)
(* notes. - Notes are stored per question and appended as extra answe *)
(* rs. - Typing while focused on options jumps into notes to keep fre *)
(* eform input fast. - The composer sub *)
module Bottom_pane_request_user_input_mod = struct
  let upstream_lines = 3998
  let constants = [
    ("NOTES_PLACEHOLDER", "\"Add notes\"");
    ("ANSWER_PLACEHOLDER", "\"Type your answer (optional)\"");
    ("MIN_COMPOSER_HEIGHT", "3");
    ("SELECT_OPTION_PLACEHOLDER", "\"Select an option to add notes\"");
    ("TIP_SEPARATOR", "\" | \"");
    ("DESIRED_SPACERS_BETWEEN_SECTIONS", "2");
    ("OTHER_OPTION_LABEL", "\"None of the above\"");
    ("OTHER_OPTION_DESCRIPTION", "\"Optionally, add details in notes (tab)\"");
    ("UNANSWERED_CONFIRM_TITLE", "\"Submit with unanswered questions?\"");
    ("UNANSWERED_CONFIRM_GO_BACK", "\"Go back\"");
    ("UNANSWERED_CONFIRM_GO_BACK_DESC", "\"Return to the first unanswered question\"");
    ("UNANSWERED_CONFIRM_SUBMIT", "\"Proceed\"");
    ("UNANSWERED_CONFIRM_SUBMIT_DESC_SINGULAR", "\"question\"");
    ("UNANSWERED_CONFIRM_SUBMIT_DESC_PLURAL", "\"questions\"");
    ("AUTO_RESOLUTION_HIDDEN_GRACE", "Duration::from_secs( 60)");
    ("AUTO_RESOLUTION_VISIBLE_COUNTDOWN", "Duration::from_secs( 60)");
  ]
  let enums = [
    ("Focus", [
       "Options"; "Notes";
     ]);
    ("AutoResolutionTiming", [
       "Disabled"; "HiddenGrace"; "VisibleCountdown"; "Due";
     ]);
  ]
  let structs = [
    ("ComposerDraft", [
       "text: String"; "text_elements: Vec<TextElement>"; "local_image_paths: Vec<PathBuf>"; "pending_pastes: Vec<(String, String)>";
     ]);
    ("AnswerState", [
       "options_state: ScrollState"; "draft: ComposerDraft"; "answer_committed: bool"; "notes_visible: bool";
     ]);
    ("UserInputRequest", [
       "request_id: RequestId"; "thread_id: ThreadId"; "questions: Vec<ToolRequestUserInputQuestion>"; "is_blocking: bool";
     ]);
    ("RequestUserInputOverlay", [
       "app_event_tx: AppEventSender"; "request: UserInputRequest"; "queue: VecDeque<UserInputRequest>"; "queued_prompt_needs_draw: bool";
       "composer: ChatComposer"; "answers: Vec<AnswerState>"; "current_idx: usize"; "paging: paging::QuestionPaging";
       "focus: Focus"; "done: bool"; "pending_submission_draft: Option<ComposerDraft>"; "confirm_unanswered: Option<ScrollState>";
       "request_started_at: Instant"; "auto_resolution_snoozed: bool"; "composer_submit_keys: Vec<KeyBinding>"; "composer_submit_hint: Option<ShortcutHint>";
       "interrupt_turn_keys: Vec<KeyBinding>"; "interrupt_turn_hint: Option<ShortcutHint>"; "list_keymap: ListKeymap";
     ]);
    ("WrappedQuestion", [
       "lines: Vec<crate::terminal_hyperlinks::HyperlinkLine>"; "starts: Vec<usize>";
     ]);
  ]
  let functions_in_order = [
    "format_auto_resolution_remaining"; "text_with_pending"; "new";
    "new_with_keymap"; "current_index"; "current_question";
    "current_answer_mut"; "current_answer"; "question_count";
    "advance_queue_or_complete_at"; "snooze_auto_resolution"; "auto_resolution_timing_at";
    "auto_resolution_next_frame_delay_at"; "maybe_auto_resolve_at"; "auto_resolution_countdown_text_at";
    "progress_prefix_text"; "has_options"; "has_numbered_options";
    "options_len"; "option_index_for_digit"; "selected_option_index";
    "notes_has_content"; "notes_ui_visible"; "wrapped_question";
    "focus_is_notes"; "confirm_unanswered_active"; "option_rows";
    "options_required_height"; "capture_composer_draft"; "save_current_draft";
    "restore_current_draft"; "notes_placeholder"; "sync_composer_placeholder";
    "clear_notes_draft"; "footer_tips"; "footer_tip_lines";
    "footer_tip_lines_with_prefix"; "wrap_footer_tips"; "footer_required_height";
    "ensure_focus_available"; "reset_for_request"; "options_len_for_question";
    "other_option_enabled_for_question"; "option_label_for_index"; "move_question";
    "jump_to_question"; "select_current_option"; "clear_selection";
    "clear_notes_and_focus_options"; "ensure_selected_for_notes"; "go_next_or_submit";
    "submit_answers"; "submit_response"; "dismiss_resolved_request";
    "open_unanswered_confirmation"; "close_unanswered_confirmation"; "unanswered_question_count";
    "unanswered_submit_description"; "first_unanswered_index"; "unanswered_confirmation_rows";
    "is_question_answered"; "unanswered_count"; "notes_input_height";
    "apply_submission_to_draft"; "apply_submission_draft"; "handle_composer_input_result";
    "handle_confirm_unanswered_key_event"; "cancel_vim_count"; "keymap_contexts";
    "prefer_esc_to_handle_key_event"; "will_interrupt_turn_on_key_event"; "handle_key_event";
    "terminal_title_requires_action"; "program_status_blocked_kind"; "on_ctrl_c";
    "is_complete"; "handle_paste"; "flush_paste_burst_if_due";
    "is_in_paste_burst"; "queued_prompt_needs_draw";
  ]
  let match_arms_in_order = [
    "AutoResolutionTiming::Disabled";
    "AutoResolutionTiming::HiddenGrace { remaining }";
    "AutoResolutionTiming::VisibleCountdown { remaining }";
    "AutoResolutionTiming::Due";
    "| AutoResolutionTiming::Due";
    "KeyCode::Esc | KeyCode::Backspace";
    "KeyCode::Up | KeyCode::Char('k')";
    "KeyCode::Down | KeyCode::Char('j')";
    "KeyCode::Enter";
    "KeyCode::Char('1') | KeyCode::Char('2')";
    "Focus::Options";
    "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k'))";
    "(_, KeyCode::Char(' '))";
    "(_, KeyCode::Backspace | KeyCode::Delete)";
    "}))";
    "(Some(ListAction::Accept), _) | (_, KeyCode::Enter)";
    "(_, KeyCode::Char(ch))";
    "Focus::Notes";
    "KeyCode::Up";
    "KeyCode::Down";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Char"; "Esc"; "Backspace"; "Up";
    "Down"; "Enter"; "PageUp"; "PageDown";
    "Left"; "Right"; "Delete"; "Tab";
  ]
  let wording = [
    "Add notes";
    "Type your answer (optional)";
    "Select an option to add notes";
    "None of the above";
    "Optionally, add details in notes (tab)";
    "Submit with unanswered questions?";
    "Go back";
    "Return to the first unanswered question";
    "Proceed";
    "pending pastes should always have matching text elements";
    "auto-resolves in {}";
    "Question {idx}/{total}";
    "No questions";
    "to add notes";
    "to clear notes";
    "to submit answer";
    "to submit all";
    "to navigate questions";
    "change question";
    "to interrupt";
    "Submit with {count} unanswered {suffix}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/mcp_server_elicitation.rs (3040 upstream lines) ---- *)
module Bottom_pane_mcp_server_elicitation = struct
  let upstream_lines = 3040
  let constants = [
    ("DECLINE_FORM", "crate::key_hint::plain(KeyCode::F(6))");
    ("ANSWER_PLACEHOLDER", "\"Type your answer\"");
    ("OPTIONAL_ANSWER_PLACEHOLDER", "\"Type your answer (optional)\"");
    ("FOOTER_SEPARATOR", "\" | \"");
    ("MIN_COMPOSER_HEIGHT", "3");
    ("MIN_OVERLAY_HEIGHT", "8");
    ("APPROVAL_FIELD_ID", "\"__approval\"");
    ("APPROVAL_ACCEPT_ONCE_VALUE", "\"accept\"");
    ("APPROVAL_ACCEPT_SESSION_VALUE", "\"accept_session\"");
    ("APPROVAL_ACCEPT_ALWAYS_VALUE", "\"accept_always\"");
    ("APPROVAL_DECLINE_VALUE", "\"decline\"");
    ("APPROVAL_CANCEL_VALUE", "\"cancel\"");
    ("APPROVAL_TOOL_PARAM_DISPLAY_LIMIT", "3");
    ("APPROVAL_TOOL_PARAM_VALUE_TRUNCATE_GRAPHEMES", "60");
    ("TOOL_TYPE_KEY", "\"tool_type\"");
    ("TOOL_ID_KEY", "\"tool_id\"");
    ("TOOL_SUGGEST_SUGGEST_TYPE_KEY", "\"suggest_type\"");
    ("TOOL_SUGGEST_REASON_KEY", "\"suggest_reason\"");
    ("TOOL_SUGGEST_INSTALL_URL_KEY", "\"install_url\"");
  ]
  let enums = [
    ("McpServerElicitationFieldInput", [
       "Select"; "Number"; "Text";
     ]);
    ("McpServerElicitationResponseMode", [
       "FormContent"; "ApprovalAction";
     ]);
    ("ToolSuggestionToolType", [
       "Connector"; "Plugin";
     ]);
    ("ToolSuggestionType", [
       "Install"; "Enable";
     ]);
  ]
  let structs = [
    ("ComposerDraft", [
       "text: String"; "text_elements: Vec<TextElement>"; "local_image_paths: Vec<PathBuf>"; "pending_pastes: Vec<(String, String)>";
     ]);
    ("McpServerElicitationOption", [
       "label: String"; "description: Option<String>"; "value: Value";
     ]);
    ("McpServerElicitationField", [
       "id: String"; "label: String"; "prompt: String"; "required: bool";
       "input: McpServerElicitationFieldInput";
     ]);
    ("ToolSuggestionRequest", [
       "tool_type: ToolSuggestionToolType"; "suggest_type: ToolSuggestionType"; "suggest_reason: String"; "tool_id: String";
       "tool_name: String"; "install_url: Option<String>";
     ]);
    ("McpToolApprovalDisplayParam", [
       "name: String"; "value: Value"; "display_name: String";
     ]);
    ("McpServerElicitationFormRequest", [
       "thread_id: ThreadId"; "server_name: String"; "environment_id: Option<String>"; "request_id: AppServerRequestId";
       "message: String"; "approval_display_params: Vec<McpToolApprovalDisplayParam>"; "response_mode: McpServerElicitationResponseMode"; "is_tool_approval: bool";
       "fields: Vec<McpServerElicitationField>"; "tool_suggestion: Option<ToolSuggestionRequest>";
     ]);
    ("McpServerElicitationAnswerState", [
       "selection: ScrollState"; "draft: ComposerDraft"; "answer_committed: bool";
     ]);
    ("McpServerElicitationOverlay", [
       "app_event_tx: AppEventSender"; "request: McpServerElicitationFormRequest"; "queue: VecDeque<McpServerElicitationFormRequest>"; "composer: ChatComposer";
       "answers: Vec<McpServerElicitationAnswerState>"; "current_idx: usize"; "done: bool"; "validation_error: Option<String>";
       "list_keymap: ListKeymap"; "composer_submit_keys: Vec<KeyBinding>"; "composer_submit_hint: Option<ShortcutHint>";
     ]);
  ]
  let functions_in_order = [
    "text_with_pending"; "from_app_server_request"; "tool_suggestion";
    "thread_id"; "server_name"; "request_id";
    "parse_tool_suggestion_request"; "approval_supports_persist_mode"; "parse_tool_approval_display_params";
    "parse_tool_approval_display_param"; "format_tool_approval_display_message"; "format_tool_approval_display_param_line";
    "format_tool_approval_display_param_value"; "parse_field"; "format_schema_number";
    "less_than"; "numeric_answer"; "parse_single_select_field";
    "new"; "new_with_keymap"; "reset_for_request";
    "field_count"; "current_index"; "current_field";
    "current_answer"; "current_answer_mut"; "capture_composer_draft";
    "restore_current_draft"; "save_current_draft"; "clear_current_draft";
    "answer_placeholder"; "current_field_is_select"; "current_field_is_secret";
    "selected_option_index"; "options_len"; "current_options";
    "option_rows"; "wrapped_prompt_lines"; "current_prompt_text";
    "footer_tips"; "footer_tip_lines"; "options_required_height";
    "input_height"; "move_field"; "jump_to_field";
    "field_value"; "required_unanswered_count"; "is_current_field_answered";
    "option_index_for_digit"; "select_current_option"; "clear_selection";
    "dismiss"; "advance_queue_or_complete"; "submit_answers";
    "dismiss_resolved_request"; "go_next_or_submit"; "apply_submission_to_draft";
    "handle_composer_input_result"; "render_prompt"; "render_input";
    "render_footer"; "desired_height"; "render";
    "cursor_pos"; "next_frame_delay"; "cancel_vim_count";
    "keymap_contexts"; "prefer_esc_to_handle_key_event"; "handle_key_event";
    "terminal_title_requires_action"; "program_status_blocked_kind"; "on_ctrl_c";
    "is_complete"; "handle_paste"; "flush_paste_burst_if_due";
    "is_in_paste_burst"; "try_consume_mcp_server_elicitation_request"; "dismiss_app_server_request";
    "wrap_footer_tips";
  ]
  let match_arms_in_order = [
    "Some(\"connector\")";
    "Some(\"plugin\")";
    "Some(\"install\")";
    "Some(\"enable\")";
    "Value::String(value)";
    "Value::Array(values)";
    "Value::String(text)";
    "McpElicitationPrimitiveSchema::String(schema)";
    "McpElicitationPrimitiveSchema::Boolean(schema)";
    "McpElicitationPrimitiveSchema::Number(mut schema)";
    "(Some(a), Some(b))";
    "(Some(a), None)";
    "(None, Some(b))";
    "(None, None)";
    "McpElicitationNumberType::Integer";
    "McpElicitationNumberType::Number";
    "McpElicitationSingleSelectEnumSchema::Untitled(schema)";
    "McpElicitationSingleSelectEnumSchema::Titled(schema)";
    "McpServerElicitationFieldInput::Select { default_idx, .. }";
    "McpServerElicitationFieldInput::Number(schema)";
    "McpServerElicitationFieldInput::Text { .. }";
    "(McpElicitationNumberType::Integer, true)";
    "(McpElicitationNumberType::Integer, false)";
    "(McpElicitationNumberType::Number, true)";
    "(McpElicitationNumberType::Number, false)";
    "Some(McpServerElicitationFieldInput::Select { options, .. })";
    "McpServerElicitationFieldInput::Select { options, .. }";
    "Ok(Some(value))";
    "Ok(None)";
    "Err(error)";
    "Some(APPROVAL_ACCEPT_ONCE_VALUE)";
    "Some(APPROVAL_ACCEPT_SESSION_VALUE)";
    "Some(APPROVAL_ACCEPT_ALWAYS_VALUE)";
    "Some(APPROVAL_DECLINE_VALUE)";
    "Some(APPROVAL_CANCEL_VALUE)";
    "} if self.current_field_is_select()";
    "(Some(ListAction::MoveUp), _) | (_, KeyCode::Up | KeyCode::Char('k'))";
    "(_, KeyCode::Backspace | KeyCode::Delete)";
    "(_, KeyCode::Char(' '))";
    "(Some(ListAction::Accept), _) | (_, KeyCode::Enter)";
    "(_, KeyCode::Char(ch))";
    "McpServerElicitationResponseMode::FormContent";
    "McpServerElicitationResponseMode::ApprovalAction";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "F"; "Char"; "Esc"; "PageUp";
    "PageDown"; "Left"; "Right"; "Up";
    "Down"; "Backspace"; "Delete"; "Enter";
  ]
  let wording = [
    "Type your answer";
    "Type your answer (optional)";
    "pending pastes should always have matching text elements";
    "Run the tool and continue";
    "Allow this request and continue";
    "Allow";
    "Run the tool and remember this choice for this session";
    "Allow this request and remember this choice for this session";
    "Allow for this session";
    "Run the tool and remember this choice for future tool calls";
    "Allow this request and remember this choice for future requests";
    "Always allow";
    "Cancel";
    "Cancel this tool call";
    "Deny";
    "Decline this request and continue";
    "Cancel this request";
    "True";
    "False";
    "Enter a finite number.";
    "Enter a whole number.";
    "Enter a number.";
    "Enter a value of at least {min}.";
    "Enter a value of at most {max}.";
    "Enter a whole number";
    "Enter a whole number (optional)";
    "Enter a number";
    "Enter a number (optional)";
    "to submit";
    "to submit all";
    "to submit answer";
    "to navigate fields";
    "change field";
    "to decline";
    "to cancel";
    "Answer required fields before submitting.";
    "No options";
    "option {selected}/{total}";
    "Field {idx}/{total}";
    "{base} ({unanswered} required unanswered)";
    "No fields";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/app_link_view.rs (1802 upstream lines) ---- *)
module Bottom_pane_app_link_view = struct
  let upstream_lines = 1802
  let constants = [
    ("MCP_CODEX_APPS_SERVER_NAME", "\"codex_apps\"");
    ("MCP_TOOL_CODEX_APPS_META_KEY", "\"_codex_apps\"");
    ("CONNECTOR_AUTH_FAILURE_META_KEY", "\"connector_auth_failure\"");
    ("CONNECTOR_AUTH_FAILURE_IS_AUTH_FAILURE_KEY", "\"is_auth_failure\"");
    ("CONNECTOR_AUTH_FAILURE_CONNECTOR_ID_KEY", "\"connector_id\"");
    ("CONNECTOR_AUTH_FAILURE_CONNECTOR_NAME_KEY", "\"connector_name\"");
  ]
  let enums = [
    ("AppLinkScreen", [
       "Link"; "InstallConfirmation";
     ]);
    ("AppLinkSuggestionType", [
       "Install"; "Enable"; "Auth"; "ExternalAction";
     ]);
  ]
  let structs = [
    ("AppLinkElicitationTarget", [
       "thread_id: ThreadId"; "server_name: String"; "request_id: AppServerRequestId";
     ]);
    ("AppLinkViewParams", [
       "app_id: String"; "title: String"; "description: Option<String>"; "instructions: String";
       "url: String"; "is_installed: bool"; "is_enabled: bool"; "suggest_reason: Option<String>";
       "suggestion_type: Option<AppLinkSuggestionType>"; "elicitation_target: Option<AppLinkElicitationTarget>";
     ]);
    ("AppLinkView", [
       "app_id: String"; "title: String"; "description: Option<String>"; "instructions: String";
       "url: String"; "is_installed: bool"; "is_enabled: bool"; "suggest_reason: Option<String>";
       "suggestion_type: Option<AppLinkSuggestionType>"; "elicitation_target: Option<AppLinkElicitationTarget>"; "app_event_tx: AppEventSender"; "screen: AppLinkScreen";
       "selected_action: usize"; "complete: bool"; "list_keymap: ListKeymap";
     ]);
  ]
  let functions_in_order = [
    "is_app_sign_in_url"; "from_url_app_server_request"; "from_codex_apps_auth_url_parts";
    "from_generic_url_parts"; "validate_external_url"; "is_allowed_chatgpt_auth_host";
    "new"; "new_with_keymap"; "action_labels";
    "move_selection_prev"; "move_selection_next"; "is_tool_suggestion";
    "is_auth_suggestion"; "is_external_action_suggestion"; "is_browser_action_suggestion";
    "resolve_elicitation"; "decline_tool_suggestion"; "open_external_url";
    "complete_external_flow_and_close"; "back_to_link_screen"; "toggle_enabled";
    "activate_selected_action"; "content_lines"; "push_suggest_reason";
    "link_content_lines"; "install_confirmation_lines"; "action_rows";
    "action_state"; "action_rows_height"; "hint_line";
    "keymap_contexts"; "handle_key_event"; "on_ctrl_c";
    "is_complete"; "sign_in_target"; "dismiss_app_server_request";
    "terminal_title_requires_action"; "program_status_blocked_kind"; "desired_height";
    "render";
  ]
  let match_arms_in_order = [
    "AppLinkScreen::Link";
    "AppLinkScreen::InstallConfirmation";
    "Some(AppLinkSuggestionType::Enable)";
    "1 if self.is_installed";
    "Some(AppLinkSuggestionType::Auth)";
    "Some(AppLinkSuggestionType::ExternalAction)";
    "Some(AppLinkSuggestionType::Install) | None";
    "Some(AppLinkSuggestionType::Install | AppLinkSuggestionType::Enable)";
    "Some(AppLinkSuggestionType::ExternalAction) | None";
  ]
  let app_events_in_order = [
    "SubmitThreadOp"; "OpenUrlInBrowser"; "RefreshConnectors";
    "SetAppEnabled";
  ]
  let key_codes_in_order = [
    "Tab"; "Esc"; "Up"; "BackTab";
    "Char"; "Down"; "Enter";
  ]
  let wording = [
    "Sign in to this app in your browser, then return here.";
    "Action required";
    "Complete the requested action in your browser, then return here.";
    "Open sign-in URL";
    "Back";
    "I already signed in";
    "Open link";
    "I finished";
    "Manage on ChatGPT";
    "Disable app";
    "Enable app";
    "Install on ChatGPT";
    "I already Installed it";
    "Use $ to insert this app into the prompt.";
    "URL";
    "Newly installed apps can take a few minutes to appear in /apps.";
    "After installed, use $ to insert this app into the prompt.";
    "Finish App Sign In";
    "Finish Authentication";
    "Finish in Browser";
    "Finish App Setup";
    "Sign in to the app on ChatGPT in the browser window that just opened.";
    "Complete authentication in the browser window that just opened.";
    "Then return here and select \"I already signed in\".";
    "Complete the requested action in the browser window that just opened.";
    "Then return here and select \"I finished\".";
    "Complete app setup on ChatGPT in the browser window that just opened.";
    "Sign in there if needed, then return here and select \"I already Installed it\".";
    "Sign-in URL:";
    "Link:";
    "Setup URL:";
    "No actions";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/hooks_browser_view.rs (1697 upstream lines) ---- *)
module Bottom_pane_hooks_browser_view = struct
  let upstream_lines = 1697
  let constants = [
    ("EVENT_COLUMN_WIDTH", "22");
    ("COUNT_COLUMN_WIDTH", "12");
    ("MAX_COMMAND_DETAIL_LINES", "3");
  ]
  let enums = [
    ("HooksBrowserPage", [
       "Events"; "Handlers";
     ]);
  ]
  let structs = [
    ("HooksBrowserView", [
       "entry: HooksListEntry"; "page: HooksBrowserPage"; "state: ScrollState"; "complete: bool";
       "app_event_tx: AppEventSender"; "keymap: ListKeymap";
     ]);
    ("EventRow", [
       "event_name: HookEventName"; "installed: usize"; "active: usize"; "needs_review: usize";
     ]);
  ]
  let functions_in_order = [
    "new"; "from_entry"; "event_rows";
    "handlers_for_event"; "selected_event"; "selected_hook_index";
    "selected_hook"; "page_len"; "open_selected_event";
    "toggle_selected_hook"; "trust_selected_hook"; "trust_all_hooks";
    "close"; "return_to_events"; "event_header_lines";
    "review_needed_total_count"; "handler_header_lines"; "review_needed_count";
    "event_table_lines"; "event_issue_lines"; "event_page_lines";
    "handler_row_lines"; "detail_lines"; "render_footer";
    "keymap_contexts"; "handle_key_event"; "is_complete";
    "on_ctrl_c"; "prefer_esc_to_handle_key_event"; "hook_is_active";
    "review_needed_message"; "hook_trust_label"; "event_label";
    "event_description"; "hook_source_summary"; "detail_source_value";
    "config_source_label";
  ]
  let match_arms_in_order = [
    "HooksBrowserPage::Events";
    "HooksBrowserPage::Handlers(event_name)";
    "None";
    "Some(message)";
    "HookTrustStatus::Modified";
    "HookTrustStatus::Untrusted";
    "HookTrustStatus::Managed | HookTrustStatus::Trusted";
    "HookHandlerMetadata::McpTool { server, tool }";
    "HookHandlerMetadata::Prompt {}";
    "HookHandlerMetadata::Agent {}";
    "_ if self.keymap.accept.is_pressed(key_event)";
    "_ if self.keymap.cancel.is_pressed(key_event)";
    "HooksBrowserPage::Handlers(_)";
    "count";
    "HookTrustStatus::Managed";
    "HookTrustStatus::Trusted";
    "HookEventName::PreToolUse";
    "HookEventName::PermissionRequest";
    "HookEventName::PostToolUse";
    "HookEventName::PreCompact";
    "HookEventName::PostCompact";
    "HookEventName::PreModelRequest";
    "HookEventName::PostModelRequest";
    "HookEventName::SessionStart";
    "HookEventName::SessionEnd";
    "HookEventName::UserPromptSubmit";
    "HookEventName::SubagentStart";
    "HookEventName::SubagentStop";
    "HookEventName::Stop";
    "HookEventName::Interrupt";
    "HookSource::Plugin";
    "| HookSource::LegacyManagedConfigMdm";
    "HookSource::System";
    "HookSource::User";
    "HookSource::Project";
    "HookSource::Mdm";
    "HookSource::SessionFlags";
    "HookSource::CloudRequirements";
    "HookSource::CloudManagedConfig";
    "HookSource::LegacyManagedConfigFile";
    "HookSource::LegacyManagedConfigMdm";
    "HookSource::Unknown";
  ]
  let app_events_in_order = [
    "SetHookEnabled"; "TrustHook"; "TrustHooks";
  ]
  let key_codes_in_order = [
    "Esc"; "Char";
  ]
  let wording = [
    "Hooks";
    "Lifecycle hooks from config and enabled plugins.";
    "Turn hooks on or off. Your changes are saved automatically.";
    "Event";
    "Installed";
    "Active";
    "Review";
    "Description";
    "Issues";
    "Unnamed hook";
    "· modified";
    "· new";
    "No hooks installed for this event.";
    "Matcher";
    "Source";
    "Command";
    "Mode";
    "Async";
    "Sync";
    "MCP Server";
    "MCP Tool";
    "Handler";
    "Prompt";
    "Agent";
    "Timeout";
    "limit: {limit} approximate tokens";
    "Context";
    "Trust";
    "trust all ·";
    "review ·";
    "details ·";
    "Managed (always on) ·";
    "trust ·";
    "toggle ·";
    "1 hook needs review before it can run.";
    "{count} hooks need review before they can run.";
    "Managed";
    "Trusted";
    "New hook - review required";
    "Modified since last trusted - review required";
    "PreToolUse";
    "PermissionRequest";
    "PostToolUse";
    "PreCompact";
    "PostCompact";
    "PreModelRequest";
    "PostModelRequest";
    "SessionStart";
    "SessionEnd";
    "UserPromptSubmit";
    "SubagentStart";
    "SubagentStop";
    "Stop";
    "Interrupt";
    "Before a tool executes";
    "When permission is requested";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/chat_composer/history_search.rs (1308 upstream lines) ---- *)
(* Composer-side Ctrl+R reverse history search state and rendering he *)
(* lpers.  The persistent and local history stores live in `chat_comp *)
(* oser_history`, but the composer owns the active search session bec *)
(* ause it has to snapshot/restore the editable draft and Vim edit st *)
(* ate, preview matches in the textarea *)
module Bottom_pane_chat_composer_history_search = struct
  let upstream_lines = 1308
  let constants : (string * string) list = []
  let enums = [
    ("HistorySearchStatus", [
       "Idle"; "Searching"; "Match"; "NoMatch";
     ]);
  ]
  let structs = [
    ("HistorySearchSession", [
       "original_draft: ComposerDraft"; "preview_draft: Option<ComposerDraft>"; "original_edit_history: EditHistory"; "original_vim_state: VimPersistentState";
       "query: String"; "status: HistorySearchStatus";
     ]);
  ]
  let functions_in_order = [
    "preview_draft"; "display_query"; "history_search_active";
    "is_history_search_key"; "is_history_search_forward_key"; "begin_history_search";
    "handle_history_search_key"; "history_search_in_direction"; "update_history_search_query";
    "cancel_history_search"; "apply_history_search_result"; "with_sparkle_history_preview";
    "history_search_footer_line"; "history_search_action_key_span"; "history_search_highlight_ranges";
    "case_insensitive_match_ranges"; "history_search_cursor_pos"; "history_search_query_cursor_pos";
  ]
  let match_arms_in_order = [
    "HistorySearchResult::Found(entry)";
    "HistorySearchResult::Pending";
    "HistorySearchResult::AtBoundary";
    "HistorySearchStatus::Idle";
    "HistorySearchStatus::Searching";
    "HistorySearchStatus::Match";
    "HistorySearchStatus::NoMatch";
  ]
  let app_events_in_order = [
    "StartFileSearch";
  ]
  let key_codes_in_order = [
    "Up"; "Down"; "Esc"; "Char";
    "Enter"; "Backspace";
  ]
  let wording = [
    "no match";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/chat_composer/slash_input.rs (1072 upstream lines) ---- *)
(* Slash-command input parsing, cursor detection, and completion help *)
(* ers.  The numeric auto-submit path used by the slash popup perform *)
(* s the same pending-paste expansion and attachment pruning, and cle *)
(* ars pending paste state on success. Slash commands with arguments  *)
(* (like `/plan` and `/review`) reuse t *)
module Bottom_pane_chat_composer_slash_input = struct
  let upstream_lines = 1072
  let constants : (string * string) list = []
  let enums = [
    ("SlashValidation", [
       "Immediate"; "Deferred";
     ]);
    ("SlashPopupInputMode", [
       "Normal"; "Restricted";
     ]);
    ("SubmissionValidation", [
       "Valid"; "UnknownCommand";
     ]);
  ]
  let structs = [
    ("InlineCommand", [
       "command: SlashCommandItem"; "rest: &'a str"; "rest_offset: usize";
     ]);
    ("SlashInput", [
       "enabled: bool"; "is_bash_mode: bool"; "command_flags: BuiltinCommandFlags"; "service_tier_commands: &'a [ServiceTierCommand]";
     ]);
  ]
  let functions_in_order = [
    "new"; "validate_submission"; "bare_command";
    "inline_command"; "should_parse_on_dequeue"; "command_element_range";
    "is_editing_command_name"; "command_popup"; "command";
    "queued_input_action"; "handle_queue_key"; "slash_input";
    "builtin_command_flags"; "set_daybreak_command_description"; "set_token_activity_command_enabled";
    "set_pets_command_enabled"; "set_goal_command_enabled"; "set_persistent_command_description";
    "rebuild_command_popup"; "set_worktrees_enabled"; "handle_key_event_with_slash_popup";
    "persistent_command_name_len"; "complete_selected_slash_command_preserving_existing_draft_tail_as_inline_args"; "sync_slash_command_elements";
    "selected_command_dispatches_immediately_on_tab"; "selected_command_completion"; "prepared_args";
    "command_popup_filter_text"; "command_under_cursor";
  ]
  let match_arms_in_order = [
    "CommandItem::Builtin(cmd)";
    "CommandItem::ServiceTier(_)";
    "CommandItem::ServiceTier(command)";
    "input";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Up"; "Char"; "Down";
    "Tab"; "Enter";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/textarea/vim_commands.rs (886 upstream lines) ---- *)
(* Semantic Vim editing transactions, character find/till motions, an *)
(* d complete-change replay.  `f`/`F` land on a matching grapheme; `t *)
(* `/`T` stop just before/after it. Forward operator motions include  *)
(* the destination, while backward motions exclude the original curso *)
(* r. All four motions share these boun *)
module Bottom_pane_textarea_vim_commands = struct
  let upstream_lines = 886
  let constants : (string * string) list = []
  let enums = [
    ("VimEdit", [
       "Editor"; "Text";
     ]);
    ("VimInsertPosition", [
       "Cursor"; "AfterCursor"; "LineStart"; "LineEnd";
       "OpenAbove"; "OpenBelow";
     ]);
    ("VimEditTarget", [
       "Character"; "Line"; "LineEnd"; "Motion";
       "Search"; "TextObject"; "Find"; "BufferJump";
     ]);
    ("VimAction", [
       "Insert"; "EnterReplaceMode"; "RestoreReplacedCharacter"; "Delete";
       "Change"; "Replace"; "ToggleCase"; "PasteAfter";
       "PasteBefore"; "Yank"; "DeleteBackward"; "DeleteForward";
       "DeleteBackwardWord"; "DeleteForwardWord"; "KillLineStart"; "KillLine";
       "KillLineEnd"; "MoveLeft"; "MoveRight"; "MoveUp";
       "MoveDown"; "MoveWordLeft"; "MoveWordRight"; "MoveLineStart";
       "MoveLineEnd";
     ]);
  ]
  let structs = [
    ("VimPersistentState", [
       "commands: VimCommandState"; "search: crate::vim_search::SearchQuery";
     ]);
    ("VimEditorEdit", [
       "action: VimAction"; "count: usize";
     ]);
    ("VimCommandState", [
       "counts: super::vim_counts::VimCounts"; "pending_change: Vec<VimEdit>"; "last_change: Vec<VimEdit>"; "changed: bool";
       "replaying: bool"; "replace_steps: Vec<VimReplaceStep>";
     ]);
    ("VimReplaceStep", [
       "cursor_before: usize"; "start: usize"; "inserted_len: usize"; "original: String";
     ]);
  ]
  let functions_in_order = [
    "is_vim_replace_mode"; "clear_vim_replace_recovery"; "absorb_prompt_prefix";
    "replace_vim_text"; "restore_vim_replaced_character"; "retract_paste_burst";
    "swap_vim_persistent_state"; "vim_repeat_actions"; "record_vim_inserted_text";
    "apply_vim_insert_action"; "start_vim_edit"; "finish_pending_vim_change";
    "vim_case_target"; "begin_vim_repeat"; "finish_vim_repeat";
    "apply_vim_edit"; "apply_vim_editor_action"; "handle_vim_extra_command";
    "handle_vim_operator_command"; "handle_vim_pending_command"; "start_vim_find";
    "find_vim_character"; "jump_to_vim_buffer_line"; "is_vim_command_target";
    "vim_command_char";
  ]
  let match_arms_in_order = [
    "VimEdit::Editor(VimEditorEdit { action, count })";
    "VimEdit::Text(text)";
    "VimAction::EnterReplaceMode";
    "VimAction::RestoreReplacedCharacter";
    "VimAction::Insert(position)";
    "VimInsertPosition::Cursor";
    "VimInsertPosition::AfterCursor";
    "VimInsertPosition::LineStart";
    "VimInsertPosition::LineEnd";
    "VimInsertPosition::OpenAbove";
    "VimInsertPosition::OpenBelow";
    "VimAction::Delete(target) | VimAction::Change(target)";
    "Target::Character | Target::Line | Target::Motion(_)";
    "VimEditTarget::Line | VimEditTarget::Motion(_)";
    "VimEditTarget::Character";
    "VimEditTarget::LineEnd";
    "VimEditTarget::Search(query)";
    "VimEditTarget::TextObject { scope, object }";
    "VimEditTarget::Find { motion, target }";
    "VimEditTarget::BufferJump { last }";
    "VimAction::Replace(ch)";
    "VimAction::ToggleCase";
    "'ß'";
    "'ᾳ'";
    "'ῃ'";
    "'ῳ'";
    "VimAction::PasteBefore";
    "VimAction::PasteAfter";
    "VimAction::Yank(snapshot)";
    "VimAction::DeleteBackward";
    "VimAction::DeleteForward";
    "VimAction::DeleteBackwardWord";
    "VimAction::DeleteForwardWord";
    "VimAction::KillLineStart";
    "VimAction::KillLine";
    "VimAction::KillLineEnd";
    "VimAction::MoveLeft";
    "VimAction::MoveRight";
    "VimAction::MoveUp";
    "VimAction::MoveDown";
    "VimAction::MoveWordLeft";
    "VimAction::MoveWordRight";
    "VimAction::MoveLineStart { move_up_at_bol }";
    "VimAction::MoveLineEnd { move_down_at_eol }";
    "VimOperator::Delete";
    "VimOperator::Change";
    "VimOperator::Yank";
    "VimPending::Replace";
    "VimPending::Find { motion, operator }";
    "Some(VimOperator::Delete)";
    "Some(VimOperator::Change)";
    "Some(VimOperator::Yank) | None";
    "VimFindMotion::Forward | VimFindMotion::TillForward";
    "VimFindMotion::Backward | VimFindMotion::TillBackward";
    "VimFindMotion::Forward";
    "VimFindMotion::Backward";
    "VimFindMotion::TillForward";
    "VimFindMotion::TillBackward";
    "VimFindMotion::Forward | VimFindMotion::Backward";
    "KeyModifiers::NONE";
    "KeyModifiers::SHIFT";
    "modifiers if crate::key_hint::is_altgr(modifiers)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Enter"; "Char";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/request_user_input/render.rs (593 upstream lines) ---- *)
module Bottom_pane_request_user_input_render = struct
  let upstream_lines = 593
  let constants = [
    ("MIN_OVERLAY_HEIGHT", "8");
    ("PROGRESS_ROW_HEIGHT", "1");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("UnansweredConfirmationData", [
       "title_line: Line<'static>"; "subtitle_line: Line<'static>"; "hint_line: Line<'static>"; "rows: Vec<crate::bottom_pane::selection_popup_common::GenericDispl";
       "state: ScrollState";
     ]);
    ("UnansweredConfirmationLayout", [
       "header_lines: Vec<Line<'static>>"; "hint_lines: Vec<Line<'static>>"; "rows: Vec<crate::bottom_pane::selection_popup_common::GenericDispl"; "state: ScrollState";
     ]);
    ("BreakPoint", [
       "span_idx: usize"; "byte_end: usize";
     ]);
  ]
  let functions_in_order = [
    "page_label"; "line_to_owned"; "desired_height";
    "render"; "cursor_pos"; "paging_hint_in_footer";
    "unanswered_confirmation_data"; "unanswered_confirmation_layout"; "unanswered_confirmation_height";
    "render_unanswered_confirmation"; "render_ui_at"; "cursor_pos_impl";
    "render_notes_input"; "render_rows_bottom_aligned"; "truncate_line_word_boundary_with_ellipsis";
  ]
  let match_arms_in_order = [
    "Some(keys)";
    "None";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "page {page}/{pages} ({keys})";
    "page {page}/{pages}";
    "· auto-resolves in 1m 00s";
    "{unanswered} unanswered question{}";
    "No choices";
    "No options";
    "option {selected}/{total}";
    "to page";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/feedback_view.rs (583 upstream lines) ---- *)
module Bottom_pane_feedback_view = struct
  let upstream_lines = 583
  let constants = [
    ("BASE_CLI_BUG_ISSUE_URL", "\"https://github.com/openai/codex/issues/new?template=3-cli.yml\"");
    ("CODEX_FEEDBACK_INTERNAL_URL", "\"http://go/codex-feedback-internal\"");
  ]
  let enums = [
    ("FeedbackAudience", [
       "OpenAiEmployee"; "External";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "should_show_feedback_connectivity_details"; "feedback_classification"; "feedback_success_cell";
    "issue_url_for_category"; "slack_feedback_url"; "feedback_selection_params";
    "make_feedback_item"; "feedback_consent_params";
  ]
  let match_arms_in_order = [
    "FeedbackCategory::BadResult";
    "FeedbackCategory::GoodResult";
    "FeedbackCategory::Bug";
    "FeedbackCategory::SafetyCheck";
    "FeedbackCategory::Other";
    "Some(_)";
    "None";
    "Some(url)";
    "| FeedbackCategory::Other";
    "FeedbackAudience::OpenAiEmployee";
    "FeedbackAudience::External";
  ]
  let app_events_in_order = [
    "OpenFeedbackConsent"; "OpenFeedbackNote";
  ]
  let wording = [
    "https://github.com/openai/codex/issues/new?template=3-cli.yml";
    "• Feedback uploaded.";
    "• Feedback recorded (no logs).";
    "{prefix} You can share this in #codex-feedback:";
    "{prefix} Please open an issue using the following URL:";
    "{prefix} Thanks for the feedback!";
    "Sentry Feedback ID:";
    "Sentry URL:";
    "Or mention your thread ID";
    "in an existing issue.";
    "Thread ID:";
    "Feedback ID:";
    "How was this?";
    "Crash, error message, hang, or broken UI/behavior";
    "bad result";
    "Output was off-target, incorrect, incomplete, or unhelpful";
    "good result";
    "Helpful, correct, high‑quality, or delightful result worth celebrating";
    "safety check";
    "Benign usage blocked due to safety checks or refusals";
    "Slowness, feature suggestion, UX feedback, or anything else";
    "Saving a ZIP does not submit feedback to OpenAI. Files may contain prompts, commands, and tool output:";
    "Files may contain prompts, commands, and tool output:";
    "Include logs and session history?";
    "client-logs.txt (if available)";
    "{GUARDIAN_MESSAGE_BOARD_ATTACHMENT_FILENAME} (agent tree, if available)";
    "Connectivity diagnostics";
    "Yes";
    "Include session logs and diagnostics in the report";
    "Keep only your note and report metadata";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/shortcut_overlay.rs (558 upstream lines) ---- *)
(* A shortcut guide built from runtime bindings. It opens as a groupe *)
(* d action list. The optional tenkeyless keyboard highlights a modif *)
(* ier layer with action callouts. Keys outside the diagram remain av *)
(* ailable in the list. If the keyboard cannot be drawn, the guide sh *)
(* ows the full action list. *)
module Bottom_pane_shortcut_overlay = struct
  let upstream_lines = 558
  let constants : (string * string) list = []
  let enums = [
    ("ShortcutView", [
       "List"; "Keyboard";
     ]);
  ]
  let structs = [
    ("ShortcutGuideKeys", [
       "view: Option<KeyCode>"; "layer: Option<KeyCode>"; "paste_image: Option<ShortcutHint>";
     ]);
    ("ModifierLayers", [
       "left: KeyModifiers"; "right: KeyModifiers"; "held: KeyModifiers"; "selected: KeyModifiers";
     ]);
    ("Entry", [
       "keys: [Option<ShortcutHint>; 2]"; "action: &'static str"; "callouts: [&'static str; 2]";
     ]);
  ]
  let functions_in_order = [
    "from_keymap"; "handle_key"; "default";
    "modifier_side"; "active"; "lights";
    "release_held"; "hint"; "key";
    "pair"; "bindings"; "key_position";
    "keyboard_fits_width"; "lines"; "guide_lines";
    "close_hint"; "footer_lines"; "render";
  ]
  let match_arms_in_order = [
    "Self::List";
    "Self::Keyboard(_)";
    "Self::Keyboard(layers)";
    "LeftShift";
    "RightShift";
    "LeftControl";
    "RightControl";
    "LeftAlt";
    "RightAlt";
    "LeftSuper";
    "RightSuper";
    "LeftHyper";
    "RightHyper";
    "LeftMeta";
    "RightMeta";
    "IsoLevel3Shift | IsoLevel5Shift";
    "KeyModifiers::NONE";
    "held";
    "hint";
    "ShortcutHint::Single(key) | ShortcutHint::Chord { prefix: key, .. }";
    "KeyCode::BackTab";
    "KeyCode::Char(ch)";
    "ShortcutHint::Single(_)";
    "ShortcutHint::Chord { .. }";
    "ShortcutView::List if keyboard_fits_width(width)";
    "ShortcutView::Keyboard(_)";
    "ShortcutView::List";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Tab"; "F"; "Modifier"; "Char";
    "BackTab"; "Esc";
  ]
  let wording = [
    "Commands";
    "Mention files";
    "Shell command";
    "New line";
    "Paste image";
    "External editor";
    "Search history";
    "Edit last message";
    "Queue message";
    "Send message";
    "Change mode";
    "Less reasoning";
    "More reasoning";
    "Voice";
    "Agents (empty prompt)";
    "Subagents (empty prompt)";
    "Previous subagent";
    "Next subagent";
    "Inspect activity";
    "Interrupt";
    "Quit";
    "Open transcript";
    "Find text";
    "Scroll";
    "Transcript page up";
    "Transcript page down";
    "Start selection";
    "Top / latest";
    "Top of transcript";
    "Latest in transcript";
    "Compose";
    "Session";
    "Transcript (open first)";
    "Keyboard shortcuts";
    "None";
    "Shift";
    "Ctrl";
    "Alt";
    "Super";
    "Hyper";
    "Meta";
    "Modifiers:";
    "(more keys)";
    "· More keys in list";
    "· Hold modifiers";
    "No shortcuts in this layer";
    "·  Keyboard unavailable";
    "… resize to see all";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/skills_toggle_view.rs (550 upstream lines) ---- *)
module Bottom_pane_skills_toggle_view = struct
  let upstream_lines = 550
  let constants = [
    ("SEARCH_PLACEHOLDER", "\"Type to search skills\"");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("SkillsToggleItem", [
       "name: String"; "skill_name: String"; "description: String"; "enabled: bool";
       "path: PathUri";
     ]);
    ("SkillsToggleView", [
       "items: Vec<SkillsToggleItem>"; "state: ScrollState"; "complete: bool"; "app_event_tx: AppEventSender";
       "header: Box<dyn Renderable>"; "footer_hint: Line<'static>"; "search_query: String"; "filtered_indices: Vec<usize>";
       "keymap: ListKeymap";
     ]);
  ]
  let functions_in_order = [
    "new"; "visible_len"; "max_visible_rows";
    "apply_filter"; "build_rows"; "toggle_selected";
    "close"; "rows_height"; "keymap_contexts";
    "handle_key_event"; "handle_paste"; "is_complete";
    "on_ctrl_c"; "desired_height"; "render";
    "skills_toggle_hint_line";
  ]
  let match_arms_in_order = [
    "_ if self.keymap.accept.is_pressed(key_event)";
    "_ if self.keymap.cancel.is_pressed(key_event)";
  ]
  let app_events_in_order = [
    "SetSkillEnabled"; "ManageSkillsClosed";
  ]
  let key_codes_in_order = [
    "Backspace"; "Char";
  ]
  let wording = [
    "Type to search skills";
    "Enable/Disable Skills";
    "Turn skills on or off. Your changes are saved automatically.";
    "no matches";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/chat_composer/footer_state.rs (534 upstream lines) ---- *)
(* Footer and status-row presentation state for the chat composer. Ow *)
(* ners schedule flash expiry redraws; replacing a draft clears its f *)
(* lash. One resolved layout supplies the status, input, popup, and h *)
(* int rectangles to each consumer. Slash-command and unified mention *)
(*  suggestions preserve passive footer *)
module Bottom_pane_chat_composer_footer_state = struct
  let upstream_lines = 534
  let constants : (string * string) list = []
  let enums = [
    ("TranscriptFocus", [
       "Passive"; "NonModalSelection"; "Keyboard";
     ]);
    ("CommandPopupPlacement", [
       "AboveComposer"; "Overlay"; "Hidden";
     ]);
  ]
  let structs = [
    ("ComposerLayout", [
       "status: Rect"; "composer: Rect"; "remote_images: Rect"; "thumbnails: Rect";
       "textarea: Rect"; "popup: Rect"; "footer: Rect";
     ]);
    ("TranscriptFooter", [
       "text: Text<'static>"; "cursor_column: Option<u16>"; "focus: TranscriptFocus";
     ]);
    ("ComposerRenderOptions", [
       "max_height: Option<u16>"; "image_previews: Option<&'a crate::transcript_image::composer::ComposerImages"; "rendered_selection: Option<&'a std::cell::RefCell<crate::rendered_selection::Ren"; "composer_gap: Option<&'a crate::bottom_pane::ComposerGap>";
       "question_preview: bool"; "hide_questions: bool"; "stream_interrupt_key: Option<ShortcutHint>"; "working_tip: Option<&'a crate::turn_tip::TurnTip>";
       "warning_count: usize"; "textarea_right_reserve: u16"; "surface_right_reserve: u16"; "separate_status_line: bool";
       "is_dialog_backdrop: bool"; "overlay_top: u16"; "floating_shortcuts: bool"; "unfocused: bool";
       "dot_reply_panel: bool"; "command_popup_placement: CommandPopupPlacement"; "footer: Option<&'a TranscriptFooter>";
     ]);
    ("FooterState", [
       "quit_shortcut_expires_at: Option<Instant>"; "quit_shortcut_key: KeyBinding"; "esc_backtrack_hint: bool"; "use_shift_enter_hint: bool";
       "mode: FooterMode"; "hint_override: Option<Vec<(String, String)>>"; "flash: Option<FooterFlash>"; "image_submit_blocked: bool";
       "context_window_percent: Option<i64>"; "context_window_used_tokens: Option<i64>"; "context_window_hidden: bool"; "collaboration_mode_indicator: Option<CollaborationModeIndicator>";
       "goal_status_indicator: Option<GoalStatusIndicator>"; "ide_context_active: bool"; "status_line_value: Option<StatusLine>"; "labeled_status_line: std::cell::RefCell<Option<StatusLine>>";
       "status_line_area: std::cell::Cell<Rect>"; "status_line_enabled: bool"; "side_conversation_context_label: Option<String>"; "active_agent_label: Option<String>";
       "external_editor_key: Option<ShortcutHint>"; "show_transcript_key: Option<ShortcutHint>"; "show_warnings_key: Option<ShortcutHint>"; "warning_notice_area: std::cell::Cell<Option<Rect>>";
       "selection_revision: std::cell::Cell<(usize, bool)>"; "find_transcript_key: Option<ShortcutHint>"; "focus_activity_key: Option<ShortcutHint>"; "insert_newline_key: Option<ShortcutHint>";
     ]);
    ("FooterFlash", [
       "line: Line<'static>"; "expires_at: Instant";
     ]);
  ]
  let functions_in_order = [
    "is_interactive"; "has_keyboard_focus"; "footer_props";
    "footer_mode"; "set_footer_hint_override"; "show_quit_shortcut_hint";
    "clear_quit_shortcut_hint"; "quit_shortcut_hint_visible"; "custom_footer_height";
    "empty_state_composer"; "resolve_render_options"; "shortcut_overlay_visible";
    "shortcut_guide_is_keyboard"; "handle_shortcut_guide_event"; "shortcuts_above_composer";
    "height_budget"; "footer_hint_height"; "render_transcript_footer";
    "footer_flash_delay"; "show_footer_flash"; "has_persistent_timer";
    "flash_visible"; "show_flash";
  ]
  let match_arms_in_order = [
    "FooterMode::HistorySearch";
    "FooterMode::EscHint";
    "FooterMode::QuitShortcutReminder if self.quit_shortcut_hint_visible()";
    "FooterMode::QuitShortcutReminder";
    "FooterMode::ComposerEmpty | FooterMode::ComposerHasDraft";
    "FooterMode::ComposerEmpty if self.is_in_paste_burst()";
    "FooterMode::ComposerEmpty";
    "FooterMode::ComposerHasDraft";
    "| FooterMode::EscHint";
    "ActivePopup::None";
    "| ActivePopup::MentionV2(_)";
    "ShortcutView::Keyboard(layers)";
    "ShortcutView::List";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/pending_input_preview.rs (532 upstream lines) ---- *)
module Bottom_pane_pending_input_preview = struct
  let upstream_lines = 532
  let constants = [
    ("PREVIEW_LINE_LIMIT", "3");
  ]
  let enums = [
    ("QuestionPresence", [
       "Absent"; "Present";
     ]);
  ]
  let structs = [
    ("PendingInputPreview", [
       "painted_steer_hint: std::cell::Cell<bool>"; "pending_steers: Vec<String>"; "rejected_steers: Vec<String>"; "queued_messages: Vec<String>";
       "edit_binding: Option<key_hint::ShortcutHint>"; "interrupt_binding: Option<key_hint::ShortcutHint>";
     ]);
    ("StatusWithSteers", [
       "status: StatusIndicator<'a>"; "previews: FlexRenderable<'a>"; "input: &'a PendingInputPreview";
     ]);
  ]
  let functions_in_order = [
    "new"; "set_edit_binding"; "set_interrupt_binding";
    "push_truncated_preview_lines"; "push_section_header"; "layout";
    "render_preview"; "wrap_preview_lines"; "render";
    "desired_height";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Left"; "Esc";
  ]
  let wording = [
    "Messages to be submitted after next tool call";
    "(press";
    "to interrupt and send immediately)";
    "Messages to be submitted at end of turn";
    "Queued follow-up inputs";
    "edit last queued message";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/feedback_note_view.rs (486 upstream lines) ---- *)
(* Collects a feedback note with audience-specific disclosure and ind *)
(* ependent log consent. The editor and submission controls remain vi *)
(* sible when the disclosure must scroll. Ctrl+S saves on local conne *)
(* ctions. Enter sends when uploads are enabled and the paste burst h *)
(* as ended. *)
module Bottom_pane_feedback_note_view = struct
  let upstream_lines = 486
  let constants = [
    ("SAVE_LOCALLY", "key_hint::ctrl(KeyCode::Char('s'))");
    ("EMPLOYEE_FEEDBACK_FAQ_URL", "\"https://go/codex-employee-feedback-faq\"");
  ]
  let enums = [
    ("IntroContent", [
       "Full"; "DisclosureOnly";
     ]);
  ]
  let structs = [
    ("FeedbackNoteView", [
       "category: FeedbackCategory"; "turn_id: Option<String>"; "app_event_tx: AppEventSender"; "share: Option<crate::app_event::FeedbackShareTarget>";
       "consent: FeedbackConsent"; "upload_audience: Option<FeedbackAudience>"; "can_save: bool"; "textarea: TextArea";
       "textarea_state: RefCell<TextAreaState>"; "paste_burst: PasteBurst"; "intro_scroll: Cell<usize>"; "intro_page_height: Cell<usize>";
       "complete: bool";
     ]);
  ]
  let functions_in_order = [
    "new"; "submit"; "handle_key_event_at";
    "handle_key_event"; "on_ctrl_c"; "is_complete";
    "handle_paste"; "desired_height"; "cursor_pos";
    "render"; "input_area"; "input_height";
    "intro_lines"; "gutter"; "feedback_title_and_placeholder";
  ]
  let match_arms_in_order = [
    "key if SAVE_LOCALLY.is_press(key)";
    "other";
    "FeedbackAudience::OpenAiEmployee";
    "FeedbackAudience::External";
    "IntroContent::Full";
    "IntroContent::DisclosureOnly";
    "None";
    "Some(FeedbackAudience::OpenAiEmployee)";
    "Some(FeedbackAudience::External)";
    "FeedbackCategory::BadResult";
    "FeedbackCategory::GoodResult";
    "FeedbackCategory::Bug";
    "FeedbackCategory::SafetyCheck";
    "FeedbackCategory::Other";
  ]
  let app_events_in_order = [
    "SubmitFeedback";
  ]
  let key_codes_in_order = [
    "Char"; "PageUp"; "PageDown"; "Esc";
    "Enter"; "Tab";
  ]
  let wording = [
    "scroll disclosure";
    "save ZIP";
    "send to OpenAI";
    "Feedback uploads are disabled.";
    "Feedback sent to OpenAI may be used to improve our models and products";
    "Feedback sent to OpenAI can be used to improve ChatGPT.";
    "Learn more";
    "You can also save feedback to a ZIP file, which is not sent to OpenAI.";
    "You can save feedback to a ZIP file, which is not sent to OpenAI.";
    "Tell us more (bad result)";
    "(optional) Write a short description to help us further";
    "Tell us more (good result)";
    "Tell us more (bug)";
    "Tell us more (safety check)";
    "(optional) Share what was refused and why it should have been allowed";
    "Tell us more (other)";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/memories_settings_view.rs (473 upstream lines) ---- *)
module Bottom_pane_memories_settings_view = struct
  let upstream_lines = 473
  let constants = [
    ("MEMORIES_DOC_URL", "\"https://developers.openai.com/codex/memories\"");
  ]
  let enums = [
    ("MemoriesSetting", [
       "Use"; "Generate";
     ]);
    ("MemoriesAction", [
       "Reset";
     ]);
    ("MemoriesMenuItem", [
       "Setting"; "Action";
     ]);
  ]
  let structs = [
    ("MemoriesSettingsView", [
       "items: Vec<MemoriesMenuItem>"; "state: ScrollState"; "reset_confirmation: Option<ScrollState>"; "complete: bool";
       "app_event_tx: AppEventSender"; "docs_link: Line<'static>"; "keymap: ListKeymap";
     ]);
  ]
  let functions_in_order = [
    "new"; "initialize_selection"; "settings_header";
    "reset_confirmation_header"; "active_state"; "active_state_mut";
    "visible_len"; "build_rows"; "toggle_selected";
    "current_setting"; "open_reset_confirmation"; "close_reset_confirmation";
    "footer_hint"; "keymap_contexts"; "handle_key_event";
    "is_complete"; "on_ctrl_c"; "save";
    "cancel"; "render"; "desired_height";
    "memories_settings_hint_line";
  ]
  let match_arms_in_order = [
    "_ if self.keymap.accept.is_pressed(key_event)";
    "_ if self.keymap.cancel.is_pressed(key_event)";
    "Some(0)";
    "Some(1) | None";
    "Some(other)";
  ]
  let app_events_in_order = [
    "ResetMemories"; "UpdateMemorySettings";
  ]
  let key_codes_in_order = [
    "Char";
  ]
  let wording = [
    "Use memories";
    "Use memories starting with the next thread";
    "Generate memories";
    "Generate memories from this thread and future threads";
    "Reset all memories";
    "Clear local memory files and summaries without changing existing threads";
    "Learn more:";
    "Memories";
    "Choose how Codex uses and creates memories. Changes are saved to config.toml";
    "Reset all memories?";
    "This clears local memory files and rollout summaries for the current Codex home.";
    "Go back";
    "Delete local memory files and rollout summaries";
    "Return to memory settings";
    "reset confirmation only renders two rows";
    "unexpected reset confirmation row: {other}";
    "No memory settings available";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/experimental_features_view.rs (467 upstream lines) ---- *)
(* Experimental controls with popup-owned discovery and configured en *)
(* ablement. Failed saves retain intent for explicit retry; cancellat *)
(* ion remains available. Retired stable features stay hidden even if *)
(*  an older server reports them as beta. *)
module Bottom_pane_experimental_features_view = struct
  let upstream_lines = 467
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("ExperimentalFeatureItem", [
       "key: String"; "name: String"; "description: String"; "enabled: bool";
       "writable: bool";
     ]);
    ("ExperimentalFeaturesView", [
       "features: Vec<ExperimentalFeatureItem>"; "initial_enabled: Vec<bool>"; "unconfirmed: Vec<String>"; "catalog_rx: Option<oneshot::Receiver<Result<Vec<ExperimentalFeature>, St";
       "discovery_status: String"; "thread_id: ThreadId"; "write_rx: Option<oneshot::Receiver<Result<FeatureWriteResult, String>>"; "state: ScrollState";
       "complete: bool"; "app_event_tx: AppEventSender"; "footer_hint: Line<'static>"; "keymap: ListKeymap";
     ]);
  ]
  let functions_in_order = [
    "new"; "header"; "initialize_selection";
    "current_hint"; "visible_len"; "build_rows";
    "toggle_selected"; "save_special_controls"; "save_changes";
    "pre_draw_tick"; "next_frame_delay"; "keymap_contexts";
    "handle_key_event"; "is_complete"; "on_ctrl_c";
    "render"; "desired_height"; "experimental_popup_hint_line";
  ]
  let match_arms_in_order = [
    "Ok(result)";
    "Err(oneshot::error::TryRecvError::Empty)";
    "Err(oneshot::error::TryRecvError::Closed)";
    "Err(error)";
    "Ok(features)";
    "_ if self.keymap.accept.is_pressed(key_event)";
    "_ if self.keymap.cancel.is_pressed(key_event)";
  ]
  let app_events_in_order = [
    "UpdateFeatureFlags"; "SaveExperimentalFeatures";
  ]
  let key_codes_in_order = [
    "Char";
  ]
  let wording = [
    "Loading server experiments…";
    "Experimental features";
    "Saving… Closing this popup will not cancel the write.";
    "Selections retained. Save to retry, or cancel to close.";
    "(read-only)";
    "Saving experimental features…";
    "Saving was interrupted. Reopen /experimental to check configured values.";
    "Discovery was interrupted";
    "No server experiments available.";
    "experimental feature discovery failed";
    "No experimental features available for now";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/slash_commands.rs (466 upstream lines) ---- *)
(* Shared helpers for filtering and matching built-in and model servi *)
(* ce-tier slash commands.  The same sandbox- and feature-gating rule *)
(* s are used by both the composer and the command popup. Centralizin *)
(* g them here keeps those call sites small and ensures they stay in  *)
(* sync. *)
module Bottom_pane_slash_commands = struct
  let upstream_lines = 466
  let constants = [
    ("GOAL_CONTROLS", "&[\"clear\", \"edit\", \"pause\", \"resume\"]");
  ]
  let enums = [
    ("SlashCommandItem", [
       "Builtin"; "ServiceTier";
     ]);
    ("CommandMatch", [
       "Exact"; "Prefix";
     ]);
  ]
  let structs = [
    ("ServiceTierCommand", [
       "id: String"; "name: String"; "description: String";
     ]);
    ("BuiltinCommandFlags", [
       "collaboration_modes_enabled: bool"; "connectors_enabled: bool"; "plugins_command_enabled: bool"; "token_activity_command_enabled: bool";
       "service_tier_commands_enabled: bool"; "daybreak_command_description: Option<&'static str>"; "goal_command_enabled: bool"; "persistent_command_description: Option<&'static str>";
       "pets_command_enabled: bool"; "dots_enabled: bool"; "voice_command_enabled: bool"; "worktrees_enabled: bool";
       "allow_elevate_sandbox: bool"; "side_conversation_active: bool";
     ]);
  ]
  let functions_in_order = [
    "accepts_args"; "command"; "supports_inline_args";
    "available_during_task"; "builtins_for_input"; "commands_for_popup";
    "queued_slash_action"; "is_goal_prompt"; "builtin_command_name";
    "find_builtin_command"; "find_slash_command"; "has_slash_command_prefix";
    "match_command_name";
  ]
  let match_arms_in_order = [
    "Self::Builtin(cmd)";
    "Self::ServiceTier(command)";
    "Self::ServiceTier(_)";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- bottom_pane/chat_composer/paste_input.rs (456 upstream lines) ---- *)
(* Classify and integrate composer pastes and capture raw paste tabs  *)
(* before completion or submission. Multiline pastes on a line beginn *)
(* ing with `> ` continue that prefix after every newline, including  *)
(* blank lines, but not after a single trailing newline. This happens *)
(*  before large pastes are collapsed,  *)
module Bottom_pane_chat_composer_paste_input = struct
  let upstream_lines = 456
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "copy_pasted_image_path"; "insert_str"; "insert_str_at_target";
    "recovery_snapshot"; "handle_paste"; "flush_pending_paste_burst";
    "paste_handoff_deadline"; "has_paste_window"; "set_disable_paste_burst";
    "prepare_typing_preview"; "finish_typing_preview"; "handle_paste_burst_flush";
    "apply_paste"; "apply_paste_with_shell_prefix"; "handle_paste_tab";
    "append_recent_paste_separator";
  ]
  let match_arms_in_order = [
    "Ok((width, height))";
    "Err(err)";
    "FlushResult::Typed(ch) if self.draft.textarea.is_vim_replace_mode()";
    "FlushResult::Typed(ch)";
    "FlushResult::Paste(pasted)";
    "FlushResult::None";
    "Ok(image)";
    "Err(error)";
  ]
  let app_events_in_order = [
    "InsertHistoryCell";
  ]
  let key_codes_in_order = [
    "Tab";
  ]
  let wording = [
    "image exceeds 20 MiB";
    "image dimensions={}x{}";
    "attached image format={}";
    "image exceeds the 1 GiB input limit";
    "Failed to paste image: {error}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

let covered_files = [
  "src/bottom_pane/request_user_input/mod.rs";
  "src/bottom_pane/mcp_server_elicitation.rs";
  "src/bottom_pane/app_link_view.rs";
  "src/bottom_pane/hooks_browser_view.rs";
  "src/bottom_pane/chat_composer/history_search.rs";
  "src/bottom_pane/chat_composer/slash_input.rs";
  "src/bottom_pane/textarea/vim_commands.rs";
  "src/bottom_pane/request_user_input/render.rs";
  "src/bottom_pane/feedback_view.rs";
  "src/bottom_pane/shortcut_overlay.rs";
  "src/bottom_pane/skills_toggle_view.rs";
  "src/bottom_pane/chat_composer/footer_state.rs";
  "src/bottom_pane/pending_input_preview.rs";
  "src/bottom_pane/feedback_note_view.rs";
  "src/bottom_pane/memories_settings_view.rs";
  "src/bottom_pane/experimental_features_view.rs";
  "src/bottom_pane/slash_commands.rs";
  "src/bottom_pane/chat_composer/paste_input.rs";
]
let covered_count = 18

(* ==== Hand-transcribed core semantics (bottom pane) ==== *)

(* bottom_pane/request_user_input/mod.rs: each question is
   answered by one option and/or notes; notes are per
   question and appended as extra answers; typing while
   focused on options jumps into notes; composer submit
   advances, last question submits all; freeform-only
   empty submits an empty answer list. *)
type request_focus = Focus_options | Focus_notes

type auto_resolution_timing =
  | Disabled
  | Hidden_grace
  | Visible_countdown
  | Due

let notes_placeholder = "Add notes"
let answer_placeholder = "Type your answer (optional)"
let select_option_placeholder = "Select an option to add notes"
let other_option_label = "None of the above"
let other_option_description = "Optionally, add details in notes (tab)"
let request_min_composer_height = 3
let tip_separator = " | "

let request_submit ~is_last =
  if is_last then `Submit_all else `Advance_to_next_question

let request_typing_focus = function
  | Focus_options -> Focus_notes
  | Focus_notes -> Focus_notes

(* notes_placeholder: options without a selection ask
   for a selection first; options with one take notes;
   freeform-only questions take the answer directly. *)
let notes_placeholder_for ~has_options ~selected_option =
  if has_options && not selected_option then
    select_option_placeholder
  else if has_options then notes_placeholder
  else answer_placeholder

(* footer submit tip: single question and non-last
   questions submit the answer; the last of several
   submits all. *)
let submit_tip_label ~question_count ~is_last_question =
  if question_count > 1 && is_last_question then
    "to submit all"
  else "to submit answer"

(* bottom_pane/mcp_server_elicitation.rs: form fields are
   select/number/text; approval mode rides the __approval
   field with these verbatim values; decline is F6. *)
type elicitation_field_input = Select | Number | Text
type elicitation_response_mode = Form_content | Approval_action

let elicitation_answer_placeholder = "Type your answer"
let elicitation_optional_placeholder = "Type your answer (optional)"
let elicitation_min_overlay_height = 8
let approval_field_id = "__approval"
let approval_values =
  [ "accept"; "accept_session"; "accept_always"; "decline"; "cancel" ]

let approval_tool_param_truncate_graphemes = 60
let decline_form_key = "F6"

(* app_link_view.rs validate_external_url /
   is_allowed_chatgpt_auth_host: https only, host
   required, no embedded credentials; when a ChatGPT
   host is required only chatgpt.com /
   chatgpt-staging.com and their subdomains pass
   (case-insensitive).  Returns the url unchanged. *)
let is_allowed_chatgpt_auth_host host =
  let host = String.lowercase_ascii host in
  let ends_with suffix =
    let n = String.length host and m = String.length suffix in
    n >= m && String.sub host (n - m) m = suffix
  in
  host = "chatgpt.com" || host = "chatgpt-staging.com"
  || ends_with ".chatgpt.com"
  || ends_with ".chatgpt-staging.com"

let validate_external_url url ~require_chatgpt_host =
  let prefix = "https://" in
  let n = String.length url and m = String.length prefix in
  if n <= m || String.sub url 0 m <> prefix then None
  else
    let rest = String.sub url m (n - m) in
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    if authority = "" || String.contains authority '@' then None
    else
      let host =
        match String.index_opt authority ':' with
        | Some i -> String.sub authority 0 i
        | None -> authority
      in
      if host = "" then None
      else if require_chatgpt_host
              && not (is_allowed_chatgpt_auth_host host)
      then None
      else Some url
