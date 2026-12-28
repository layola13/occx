(* MCP elicitation form semantics (approval required-fields).
   Upstream: bottom_pane/mcp_server_elicitation.rs at
   52baeae: consts (APPROVAL_FIELD_ID="__approval", values
   accept/accept_session/accept_always/decline/cancel,
   DECLINE_FORM=F6, placeholders, display limits), field
   input enum + field/answer-state structs, response modes,
   fn order (form build/validate/submit flow), key arms,
   verbatim wording. Hybrid gate: approval values map to
   opencode Once/Always/Reject interaction (permission.ml
   reuse, wired in occx/lib/codex_permission.ml) with codex
   labels/keys (codex_approval_render). STUB cleared (was
   codex_approval.ml required-fields form).
   ococ reuse: permission.ml interaction + tui_dialog
   picker + tui_input editor at wiring. *)

(* Approval value -> hybrid gate choice *)
let approval_choice_of_value = function
  | "accept" -> Some "Once"
  | "accept_session" -> Some "AlwaysSession"
  | "accept_always" -> Some "Always"
  | "decline" -> Some "Reject"
  | "cancel" -> Some "Cancel"
  | _ -> None

(* bottom_pane/mcp_server_elicitation.rs: 3039 lines *)
let elicitation_consts = [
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

let elicitation_enums = [
  ("McpServerElicitationResponseMode", "FormContent | ApprovalAction");
  ("ToolSuggestionToolType", "Connector | Plugin");
  ("ToolSuggestionType", "Install | Enable");
]

let elicitation_structs = [
  ("ComposerDraft", "text: String; text_elements: Vec<TextElement>; local_image_paths: Vec<PathBuf>; pending_pastes: Vec<(String");
  ("McpServerElicitationOption", "label: String; description: Option<String>; value: Value");
  ("McpServerElicitationField", "id: String; label: String; prompt: String; required: bool; input: McpServerElicitationFieldInput");
  ("ToolSuggestionRequest", "pub(crate) tool_type: ToolSuggestionToolType; pub(crate) suggest_type: ToolSuggestionType; pub(crate) suggest_reason: String; pub(crate) tool_id: String; pub(crate) tool_name: String; pub(crate) install_url: Option<String>");
  ("McpToolApprovalDisplayParam", "name: String; value: Value; display_name: String");
  ("McpServerElicitationFormRequest", "thread_id: ThreadId; server_name: String; environment_id: Option<String>; request_id: AppServerRequestId; message: String; approval_display_params: Vec<McpToolApprovalDisplayParam>; response_mode: McpServerElicitationResponseMode; is_tool_approval: bool; fields: Vec<McpServerElicitationField>; tool_suggestion: Option<ToolSuggestionRequest>");
  ("McpServerElicitationAnswerState", "selection: ScrollState; draft: ComposerDraft; answer_committed: bool");
  ("McpServerElicitationOverlay", "app_event_tx: AppEventSender; request: McpServerElicitationFormRequest; queue: VecDeque<McpServerElicitationFormRequest>; composer: ChatComposer; answers: Vec<McpServerElicitationAnswerState>; current_idx: usize; done: bool; validation_error: Option<String>; list_keymap: ListKeymap; composer_submit_keys: Vec<KeyBinding>; composer_submit_hint: Option<ShortcutHint>");
]

let elicitation_fns = [
  "text_with_pending";
  "from_app_server_request";
  "tool_suggestion";
  "thread_id";
  "server_name";
  "request_id";
  "parse_tool_suggestion_request";
  "approval_supports_persist_mode";
  "parse_tool_approval_display_params";
  "parse_tool_approval_display_param";
  "format_tool_approval_display_message";
  "format_tool_approval_display_param_line";
  "format_tool_approval_display_param_value";
  "parse_field";
  "format_schema_number";
  "less_than";
  "numeric_answer";
  "parse_single_select_field";
  "new";
  "new_with_keymap";
  "reset_for_request";
  "field_count";
  "current_index";
  "current_field";
  "current_answer";
  "current_answer_mut";
  "capture_composer_draft";
  "restore_current_draft";
  "save_current_draft";
  "clear_current_draft";
  "answer_placeholder";
  "current_field_is_select";
  "current_field_is_secret";
  "selected_option_index";
  "options_len";
  "current_options";
  "option_rows";
  "wrapped_prompt_lines";
  "current_prompt_text";
  "footer_tips";
  "footer_tip_lines";
  "options_required_height";
  "input_height";
  "move_field";
  "jump_to_field";
  "field_value";
  "required_unanswered_count";
  "is_current_field_answered";
  "option_index_for_digit";
  "select_current_option";
  "clear_selection";
  "dismiss";
  "advance_queue_or_complete";
  "submit_answers";
  "dismiss_resolved_request";
  "go_next_or_submit";
  "apply_submission_to_draft";
  "handle_composer_input_result";
  "render_prompt";
  "render_input";
  "render_footer";
  "desired_height";
  "render";
  "cursor_pos";
  "next_frame_delay";
  "cancel_vim_count";
  "keymap_contexts";
  "prefer_esc_to_handle_key_event";
  "handle_key_event";
  "terminal_title_requires_action";
  "program_status_blocked_kind";
  "on_ctrl_c";
  "is_complete";
  "handle_paste";
  "flush_paste_burst_if_due";
  "is_in_paste_burst";
  "try_consume_mcp_server_elicitation_request";
  "dismiss_app_server_request";
  "wrap_footer_tips";
  "test_sender";
  "form_request";
  "request_id";
  "from_form_request";
  "empty_object_schema";
  "tool_approval_meta";
  "snapshot_buffer";
  "render_snapshot";
  "parses_boolean_form_request";
  "empty_object_schema_uses_approval_actions";
  "empty_tool_approval_schema_uses_approval_actions";
  "tool_suggestion_meta_is_parsed_into_request_payload";
  "plugin_tool_suggestion_meta_without_install_url_is_parsed_into_request_payload";
  "tool_approval_display_params_prefer_explicit_display_order";
  "rejects_numbers_outside_integer_bounds";
  "submit_sends_accept_with_typed_content";
  "horizontal_list_keys_move_between_select_fields";
  "switching_fields_clears_length_validation_flash";
  "text_fields_inherit_composer_chord_context_and_submit_binding";
  "empty_tool_approval_schema_session_choice_sets_persist_meta";
  "empty_tool_approval_schema_always_allow_sets_persist_meta";
  "ctrl_c_cancels_elicitation";
  "queues_requests_fifo";
  "resolved_request_dismisses_overlay_without_emitting_events";
  "form_prompt_preserves_the_complete_wrapped_url_destination";
  "boolean_form_snapshot";
  "approval_form_tool_approval_snapshot";
  "message_only_form_snapshot";
  "message_only_form_with_persist_options_snapshot";
  "approval_form_tool_approval_with_persist_options_snapshot";
  "approval_form_tool_approval_with_param_summary_snapshot";
]

let elicitation_key_arms = [
  "KeyCode::Up";
  "KeyCode::Down";
  "KeyCode::Backspace";
  "KeyEventKind::Repeat";
  "KeyCode::Char";
  "KeyCode::Enter";
  "KeyCode::Char";
]

let elicitation_strings = [
  "Type your answer";
  "Type your answer (optional)";
  " | ";
  "__approval";
  "accept";
  "accept_session";
  "accept_always";
  "decline";
  "cancel";
  "tool_type";
  "tool_id";
  "suggest_type";
  "suggest_reason";
  "install_url";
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
  "connector";
  "plugin";
  "install";
  "enable";
  "name";
  "display_name";
  "value";
  "));\n    }\n    let mut message = sections.join(";
  "True";
  "False";
  "Enter a finite number.";
  "Enter a whole number.";
  "Enter a number.";
  "Enter a value of at least {min}.";
  "Enter a value of at most {max}.";
  "submit";
  "Enter a whole number";
  "Enter a whole number (optional)";
  "Enter a number";
  "Enter a number (optional)";
  "Server: {server}\\n\\n{request_message}";
  "\\n\\n";
  "to submit";
  "to submit all";
  "to submit answer";
  "←/→";
  "to navigate fields";
  "change field";
  "to decline";
  "esc";
  "to cancel";
  "Answer required fields before submitting.";
  "No options";
  "option {selected}/{total}";
  "Field {idx}/{total}";
  "No fields";
  "mcp_server_elicitation_consent_tests.rs";
  "thread-1";
  "turn-1";
  "server-1";
  "test schema should deserialize";
  "request-1";
  "type";
  "object";
  "properties";
  "Allow this request?";
  "confirmed";
  "boolean";
  "title";
  "Confirm";
  "description";
  "Approve the pending action.";
  "required";
  "expected supported form";
  "expected approval fallback";
  "Suggest Google Calendar";
  "codex_approval_kind";
  "tool_suggestion";
  "Plan and reference events from your calendar";
  "connector_2128aebfecb84f64a069897515042a44";
  "tool_name";
  "Google Calendar";
  "expected tool suggestion form";
  "Suggest Slack";
  "Install the Slack plugin to search messages";
  "slack@openai-curated";
  "Slack";
  "Allow Calendar to create an event";
  "zeta";
  "alpha";
  "calendar_id";
  "primary";
  "Calendar";
  "Roadmap review";
  "Title";
  "number";
  "minimum";
  "maximum";
  "#,\n            i128::MIN,\n            i128::MAX\n        ))\n        .unwrap();\n        for answer in [";
  ", ";
  "Complete your order";
  "amount";
  "integer";
  "price";
  "default";
  "reference";
  "tip";
  "9007199254740992";
  "1.5";
  "9007199254740994";
  ");\n        insta::assert_snapshot!(";
]

