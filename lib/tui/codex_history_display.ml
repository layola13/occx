(* History-cell per-cell display details + activity groups.
   Upstream: history_cell/*.rs (non-test) +
   chatwidget/{activity_groups,activity_presentation,
   dynamic_activity}.rs at 52baeae: per cell file, display
   fn order, enum/struct shape, and verbatim display
   strings (prefixes/bullets/labels). Painting substrate is
   codex_buffer (cell diff) + codex_history_render spans.
   STUB cleared (was codex_history_cell.ml activity-group
   display details).
   ococ reuse: mini scrollback model + tui_message
   markdown/diff kernel at wiring. *)

(* history_cell/activity_details.rs: 52 lines *)
let hc_activity_details_fns = [
  "push";
  "prepend";
  "lines_after";
]

let hc_activity_details_enums = []

let hc_activity_details_structs = [
  ("ActivityDetails", "entries: Vec<(usize");
]

let hc_activity_details_display_strings = []

(* history_cell/activity_group.rs: 32 lines *)
let hc_activity_group_fns = [
  "new";
  "push_detail";
  "prepend";
]

let hc_activity_group_enums = []

let hc_activity_group_structs = [
  ("ActivityGroup", "pub(crate) calls: Vec<T>; pub(crate) details: ActivityDetails");
]

let hc_activity_group_display_strings = []

(* history_cell/activity_preview.rs: 20 lines *)
let hc_activity_preview_fns = [
  "clipped_line";
]

let hc_activity_preview_enums = [
  ("ActivityDisclosure", "Generic");
]

let hc_activity_preview_structs = []

let hc_activity_preview_display_strings = []

(* history_cell/approvals.rs: 351 lines *)
let hc_approvals_fns = [
  "truncate_exec_snippet";
  "exec_snippet";
  "non_empty_exec_snippet";
  "new_approval_decision_cell";
  "subject";
  "new_guardian_denied_patch_request";
  "new_guardian_denied_action_request";
  "new_guardian_timed_out_patch_request";
  "new_guardian_timed_out_action_request";
  "new_review_status_line";
]

let hc_approvals_enums = [
  ("ApprovalDecisionActor", "User | Guardian");
]

let hc_approvals_structs = []

let hc_approvals_display_strings = [
  "approved";
  " codex to run ";
  " this time";
  " this request";
  "✔ ";
  " codex network access to ";
  " codex to always run commands that start with ";
  " every time this session";
  "persisted";
  " Codex network access to ";
  "✗ ";
  "denied";
  " and saved that rule";
  "did not approve";
  "Request ";
  " for codex to run ";
  "Review ";
  "timed out";
  " before codex could run ";
  " before this request could be approved";
  " before codex could access ";
  "canceled";
  " the request to run ";
  " the request for codex network access to ";
  "  ";
  "You ";
  "Auto-reviewer ";
  " for codex to apply ";
  "a patch touching ";
  " files";
  " for ";
  " before codex could apply ";
  " before ";
]

(* history_cell/async_questions.rs: 82 lines *)
let hc_async_questions_fns = [
  "title_ranges";
  "render";
]

let hc_async_questions_enums = []

let hc_async_questions_structs = []

let hc_async_questions_display_strings = [
  "\\r\\n";
  ");\n            let Some(after_option) = rest\n                .trim_start_matches('\\n')\n                .strip_prefix(";
  "? ";
  "  ";
]

(* history_cell/async_replies.rs: 119 lines *)
let hc_async_replies_fns = [
  "render";
  "mark_as_prose";
  "wrap";
]

let hc_async_replies_enums = []

let hc_async_replies_structs = []

let hc_async_replies_display_strings = [
  "Re: ";
  "↪ ";
  "  ";
]

(* history_cell/base.rs: 286 lines *)
let hc_base_fns = [
  "new";
  "with_tool_header";
  "with_tool_label";
  "display_lines";
  "raw_lines";
  "tool_call_labels";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new";
  "new_hyperlink_lines";
  "with_tool_header";
  "with_tool_label";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new";
  "warning_entries";
  "live_raw_lines";
  "warning_keys";
  "compact_hyperlink_lines";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "has_stable_transcript_height";
]

let hc_base_enums = []

let hc_base_structs = [
  ("PlainHistoryCell", "pub(super) lines: Vec<Line<'static>>");
  ("LabeledToolCell", "cell: C; label: String");
  ("WebHyperlinkHistoryCell", "lines: Vec<HyperlinkLine>");
  ("PrefixedWrappedHistoryCell", "text: Text<'static>; initial_prefix: Line<'static>; subsequent_prefix: Line<'static>");
  ("CompositeHistoryCell", "pub(super) parts: Vec<Box<dyn HistoryCell>>");
]

let hc_base_display_strings = [
  " · ";
  "base_tests.rs";
]

(* history_cell/computer_activity.rs: 294 lines *)
let hc_computer_activity_fns = [
  "default";
  "detailed_hyperlink_lines";
  "call_ids";
  "prepend";
  "start";
  "complete";
  "is_active";
  "mark_failed";
  "has_image";
  "preview";
  "error_preview";
  "tool_call_labels";
  "append_reasoning";
  "compact_hyperlink_lines";
  "display_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "activity_ids";
  "raw_lines";
  "transcript_animation_tick";
]

let hc_computer_activity_enums = []

let hc_computer_activity_structs = [
  ("ComputerActivityCell", "pub(crate) group: ActivityGroup<McpToolCallCell>");
]

let hc_computer_activity_display_strings = [
  "Script error:";
  "  └ ";
  ".dim());\n        let label = if active.is_some() {\n            ";
  "\n        } else {\n            ";
  "\n        };\n        let unit = if count == 1 { ";
  " } else { ";
  " };\n        let mut header = vec![\n            bullet,\n            ";
  ".into(),\n            label.bold(),\n            format!(";
  ").dim(),\n        ];\n        if failures > 0 {\n            header.push(format!(";
  "  ";
  "title";
  "Computer action";
  "Failed: {error}";
  "Failed: {title} — {error}";
  "Failed: {title}";
  "Captured screenshot · {title}";
  "  ├ ";
  "mcp:{id}";
  "computer_activity_tests.rs";
]

(* history_cell/delivered_prompt.rs: 103 lines *)
let hc_delivered_prompt_fns = [
  "new";
  "from_tool_output";
  "render_lines";
  "display_lines";
  "display_hyperlink_lines";
  "retained_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
]

let hc_delivered_prompt_enums = []

let hc_delivered_prompt_structs = [
  ("DeliveredPromptCell", "heading: String; markdown: String");
]

let hc_delivered_prompt_display_strings = [
  "Sent by Codex from task {source_thread_id}";
  "Sent by scheduled task";
  "Prompt";
  "  ";
  "• ";
]

(* history_cell/dynamic.rs: 285 lines *)
let hc_dynamic_fns = [
  "from_item";
  "call_id";
  "is_active";
  "update_from_item";
  "mark_interrupted";
  "from_item";
  "is_active";
  "header";
  "output_lines";
  "is_pending_tool";
  "tool_call_labels";
  "has_stable_transcript_height";
  "activity_ids";
  "display_lines";
  "compact_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
]

let hc_dynamic_enums = []

let hc_dynamic_structs = [
  ("DynamicToolCallCell", "call_id: String; data: Arc<RwLock<DynamicToolCallData>>");
  ("DynamicToolCallData", "name: String; arguments: Value; status: DynamicToolCallStatus; interrupted: bool; output: Option<Vec<String>>; duration_ms: Option<i64>");
]

let hc_dynamic_display_strings = [
  "Interrupted before this tool returned a result.";
  "<image content>";
  "<audio content>";
  ".red().bold(), ";
  ")\n        } else {\n            match self.status {\n                DynamicToolCallStatus::InProgress => (";
  ".dim(), ";
  "),\n                DynamicToolCallStatus::Completed => (";
  ".green(), ";
  "),\n                DynamicToolCallStatus::Failed => (";
  "),\n            }\n        };\n        let mut line = Line::from(vec![\n            marker,\n            ";
  ".into(),\n            verb.bold(),\n            ";
  " · {duration_ms}ms";
  "(no output)";
  "(output unavailable)";
  "• ";
  "dynamic:{}";
  "  … {skip} earlier lines hidden";
  "  └ ";
  "    ";
  "Arguments: {args}";
  "Arguments: {}";
  "dynamic_tests.rs";
]

(* history_cell/exec.rs: 274 lines *)
let hc_exec_fns = [
  "new";
  "tool_call_labels";
  "display_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new_unified_exec_interaction";
  "new";
  "display_lines";
  "raw_lines";
  "desired_height";
  "new_unified_exec_processes_output";
]

let hc_exec_enums = []

let hc_exec_structs = [
  ("UnifiedExecInteractionCell", "command_display: Option<String>; stdin: String");
  ("UnifiedExecProcessesCell", "processes: Vec<UnifiedExecProcessDetails>");
  ("UnifiedExecProcessDetails", "pub(crate) command_display: String; pub(crate) recent_chunks: Vec<String>");
]

let hc_exec_display_strings = [
  "Waited for terminal";
  "Sent terminal input";
  "• Waited for background terminal";
  "↳ ";
  "Interacted with background terminal";
  " · ";
  "  └ ";
  "    ";
  "Waited for background terminal: {command}";
  "Waited for background terminal";
  "Interacted with background terminal: {command}";
  "Background terminals";
  ".into());\n\n        if self.processes.is_empty() {\n            out.push(";
  ".italic().into());\n            return out;\n        }\n\n        let prefix = ";
  ";\n        let prefix_width = display_width(prefix);\n        let truncation_suffix = ";
  " | ";
  " => ";
  "    ↳ ";
  "      ";
  "... and {remaining} more running";
  "/ps";
]

(* history_cell/hook_cell.rs: 803 lines *)
let hc_hook_cell_fns = [
  "new_active";
  "new_completed";
  "is_empty";
  "is_active";
  "should_flush";
  "take_completed_persistent_runs";
  "has_visible_running_run";
  "running_status_summary";
  "running_status_summary_at";
  "advance_time";
  "start_run";
  "complete_run";
  "add_completed_run";
  "next_timer_deadline";
  "expire_quiet_runs_now_for_test";
  "reveal_running_runs_now_for_test";
  "reveal_running_runs_after_delayed_redraw_for_test";
  "output_lines";
  "display_lines";
  "raw_lines";
  "expire_quiet_linger_now_for_test";
  "reveal_running_now_for_test";
  "reveal_running_after_delayed_redraw_for_test";
  "push_full_hook_output_entry";
  "pending";
  "completed";
  "is_active";
  "has_persistent_output";
  "is_running_visible";
  "reveal_if_due";
  "next_timer_deadline";
  "quiet_linger_expired";
  "complete_quiet_success";
  "new_active_hook_cell";
  "new_completed_hook_cell";
  "hook_run_is_quiet_success";
  "hook_completed_bullet";
  "completed_hook_system_message_uses_dim_provenance_and_hides_context";
  "completed_hook_system_message_renders_ansi_styles";
  "completed_hook_with_only_context_is_quiet_on_every_tui_surface";
  "running_hook_summary_uses_only_revealed_messages";
  "completed_hook_non_context_entries_are_not_truncated";
  "unsuccessful_hooks_use_bold_red_bullets_and_actionable_details";
  "completed_stop_hook_multiline_system_message_prefixes_first_line_only";
  "completed_hook_cell";
  "line_texts";
  "line_text";
  "hook_run_summary";
]

let hc_hook_cell_enums = []

let hc_hook_cell_structs = [
  ("HookCell", "or have persistent output to render. runs: Vec<HookRunCell>");
  ("HookRunCell", "/// Stable protocol id used to match begin/end updates for the same hook invocation. id: String; /// Optional hook-supplied detail shown next to the running header. status_message: Option<String>; /// Rendering lifecycle for this run. state: HookRunState");
]

let hc_hook_cell_display_strings = [
  "  ";
  "    ";
  "Running hook";
  "Running hooks";
  "↳ Hook · ";
  "Hook completed";
  "Hook failed";
  "Blocked by hook";
  "Hook stopped";
  "Hook running";
  ".into());\n        } else {\n            lines.push(format!(";
  ".green().bold(),\n        HookRunStatus::Blocked | HookRunStatus::Failed | HookRunStatus::Stopped => ";
  ".red().bold(),\n        HookRunStatus::Running => ";
  "Heads up from the hook";
  "Private model-facing project instructions";
  "↳ Hook · Heads up from the hook";
  "\\x1b[1;92mStyled output\\nacross lines\\x1b[0m plain";
  "↳ Hook · Styled output";
  "    across lines plain";
  "completed_hook_system_message_ansi_styles";
  "## Working Memory Recall\\n\\nSource: Codex compaction";
  "   ";
  "checking policy";
  "  checking policy  ";
  "scanning secrets";
  "fast";
  "another message";
  "slow";
  "Running hook (5s)";
  "first\\nsecond\\nthird\\nfourth\\nfifth";
  "),\n                ";
  ",\n                ";
  "• Hook failed";
  "• Blocked by hook";
  "• Hook stopped";
  "Policy prevented this action.";
  "  └ {detail}";
  "Heads up\\n\\u{301}\\nReview generated files\\n";
  "↳ Hook · Heads up";
  "    \\u{301}";
  "    Review generated files";
  "hook-1";
  "/tmp/hooks.json";
  "checking output policy";
]

(* history_cell/markdown_render_cache.rs: 55 lines *)
let hc_markdown_render_cache_fns = [
  "render";
]

let hc_markdown_render_cache_enums = []

let hc_markdown_render_cache_structs = [
  ("MarkdownRenderCache", "pub(super) cached: Mutex<Option<(MarkdownRenderCacheKey");
  ("MarkdownRenderCacheKey", "pub(super) width: u16; pub(super) list_spacing: ListSpacing; pub(super) syntax_theme_revision: u64; pub(super) terminal_fg: Option<(u8; pub(super) terminal_bg: Option<(u8; pub(super) color_level: crate::terminal_palette::StdoutColorLevel; pub(super) document_links: crate::markdown_render::preferences::DocumentLinks");
]

let hc_markdown_render_cache_display_strings = []

(* history_cell/mcp.rs: 730 lines *)
let hc_mcp_fns = [
  "mcp_auth_status_label";
  "is_computer_activity";
  "new";
  "call_id";
  "update_progress";
  "complete";
  "success";
  "mark_failed";
  "freeze_snapshot";
  "result_kind";
  "render_hyperlink_lines";
  "render_detail_lines";
  "result_block_text";
  "tool_call_labels";
  "activity_ids";
  "compact_hyperlink_lines";
  "display_lines";
  "transcript_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "transcript_animation_tick";
  "mcp_header_line";
  "new_active_mcp_tool_call";
  "empty_mcp_output";
  "new_mcp_tools_output_from_statuses";
  "new";
  "display_lines";
  "raw_lines";
  "transcript_animation_tick";
  "new_mcp_inventory_loading";
  "format_mcp_invocation";
]

let hc_mcp_enums = [
  ("McpToolCallRenderMode", "");
]

let hc_mcp_structs = [
  ("McpToolCallCell", "call_id: String; invocation: McpInvocation; progress: Option<String>; start_time: Instant; duration: Option<Duration>; result: Option<Result<McpToolResult; frozen: bool; animations_enabled: bool");
  ("McpInvocation", "pub(crate) server: String; pub(crate) environment_id: Option<String>; pub(crate) tool: String; pub(crate) arguments: Option<serde_json::Value>");
  ("NodeReplExecOutput", "exit_code: i64; output: String");
  ("McpInventoryLoadingCell", "start_time: Instant; animations_enabled: bool");
]

let hc_mcp_display_strings = [
  "mcp_result.rs";
  "mcp_preview.rs";
  "mcp_active.rs";
  "computer_activity.rs";
  "mcp_tests.rs";
  "Unknown";
  "Unsupported";
  "Not logged in";
  "Bearer token";
  "OAuth";
  "cua_repl";
  "interrupted";
  "js";
  ".green().bold(),\n            Some(false) => ";
  ".dim()),\n        };\n        let header_text = if status.is_some() {\n            ";
  "\n        } else {\n            ";
  "title";
  ".into()];\n        if title.is_none() {\n            compact_spans.extend([header_text.bold(), ";
  ".into())\n                .subsequent_indent(";
  "  └ ";
  "    ";
  "Returned image";
  "Error: {error}";
  "Script completed\\n";
  "\\nOutput:\\n";
  "Called";
  "Failed";
  "Calling";
  " · ";
  "mcp:{}";
  "Error: {err}";
  "    See the ";
  "MCP docs";
  " to configure them.";
  "/mcp";
  "),\n        HyperlinkLine::new(vec![";
  ".into(), ";
  ".bold()].into()),\n        HyperlinkLine::from(";
  "),\n        HyperlinkLine::new(";
  ".into(),\n        vec![";
  ".bold()].into(),\n        ";
  "  • No MCP tools available.";
  "connected";
  "starting";
  "authentication required";
  "failed";
  "not started";
  "disabled";
  "cancelled";
  "unknown";
  "tool";
  "tools";
  "  • ";
  ": ";
  " ({count} {unit})";
  "    • Auth: ";
  "    • Tools: (none)";
  "    • Tools: ";
  ", ";
  "    • Resources: (none)";
]

(* history_cell/mcp_active.rs: 152 lines *)
let hc_mcp_active_fns = [
  "calls";
  "calls_mut";
  "start";
  "update_progress";
  "complete";
  "mark_failed";
  "freeze_snapshot";
  "is_empty";
  "take_completed";
  "is_pending_tool";
  "has_stable_transcript_height";
  "tool_call_labels";
  "activity_ids";
  "display_lines";
  "display_hyperlink_lines";
  "compact_hyperlink_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "transcript_animation_tick";
]

let hc_mcp_active_enums = []

let hc_mcp_active_structs = []

let hc_mcp_active_display_strings = []

(* history_cell/mcp_preview.rs: 141 lines *)
let hc_mcp_preview_fns = [
  "compact_tool_name";
  "compact_mcp_lines";
]

let hc_mcp_preview_enums = []

let hc_mcp_preview_structs = []

let hc_mcp_preview_display_strings = [
  "title";
  "))\n            .filter(|title| !title.is_empty())\n            .unwrap_or_else(|| format!(";
  " (environment {environment_id})";
  ".green().bold(), ";
  "),\n            Some(false) => (";
  ".red().bold(), ";
  ".dim()),\n                ";
  ".into(),\n                verb.bold(),\n                ";
  "Script completed\\n";
  "\\nOutput:\\n";
  "Returned image";
  "Error: ";
  "  └ ";
  "    ";
]

(* history_cell/mcp_result.rs: 188 lines *)
let hc_mcp_result_fns = [
  "new";
  "render_full";
  "text";
  "render";
  "decode_mcp_image";
]

let hc_mcp_result_enums = [
  ("McpResultKind", "Standard | NodeRepl");
  ("McpContentDisplay", "Text(String) | Summary(Cow<'static | Json(String)");
]

let hc_mcp_result_structs = [
  ("McpToolResult", "pub(super) content: Vec<McpContentBlock>; pub(super) is_error: bool; pub(super) has_image: bool");
  ("McpContentBlock", "display: McpContentDisplay; pub(super) is_image: bool; /// Code mode uses a top-level `text` field even on malformed or non-text blocks. original_text: Opt");
]

let hc_mcp_result_display_strings = [
  "text";
  "Returned image";
  "<audio content>";
  "embedded resource: {uri}";
  "<unknown embedded resource>";
  "link: {}";
  "data:";
  "Failed to decode image data: {e}";
  "Failed to guess image format: {e}";
  "Image decoding failed: {e}";
]

(* history_cell/messages.rs: 978 lines *)
let hc_messages_fns = [
  "build_user_message_lines_with_elements";
  "user_message_element_style";
  "cloud_prompt_id";
  "with_cloud_prompt_id";
  "with_async_replies";
  "is_spoken";
  "uses_markdown";
  "has_visible_content";
  "image_labels_not_in_message";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "compact_hyperlink_lines";
  "raw_lines";
  "wrap_user_message";
  "markdown_source";
  "set_source_item_id";
  "source_item_id";
  "is_transcript_only";
  "new";
  "lines";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new";
  "new_hyperlink_lines";
  "retained_reply";
  "reply_scrollback";
  "reply_colors";
  "display_lines";
  "display_hyperlink_lines";
  "scrollback_lines";
  "retained_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "is_stream_continuation";
  "display_lines";
  "raw_lines";
  "desired_height";
  "from_parsed_message";
  "with_copy_source";
  "new";
  "new_with_inline_visualizations";
  "with_completed_item";
  "with_phase";
  "with_questions";
  "new_spoken";
  "normalize_whitespace_only_hyperlink_lines";
  "render_lines";
  "copy_source";
  "display_lines";
  "display_hyperlink_lines";
  "scrollback_lines";
  "retained_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "has_stable_transcript_height";
  "eq";
  "new";
  "display_lines";
  "display_hyperlink_lines";
  "retained_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "is_stream_continuation";
  "new_user_prompt";
  "new_spoken_user_prompt";
  "new_reasoning_summary_block";
  "split_reasoning_summary_parts";
]

let hc_messages_enums = []

let hc_messages_structs = [
  ("UserHistoryCell", "pub message: String; pub text_elements: Vec<TextElement>; pub local_image_paths: Vec<PathBuf>; pub remote_image_urls: Vec<Arc<str>>; pub(crate) presentation: UserMessagePresentation");
  ("UserMessagePresentation", "kind: UserMessageKind; cloud_prompt_id: Option<String>");
  ("ReasoningSummaryCell", "_header: String; content: String; /// Session cwd used to render local file links inside the reasoning body. cwd: PathBuf; transcript_only: bool; /// Persisted identity verifies page folds without comparing rendered reasoning text. source_item_id");
  ("AgentMessageCell", "lines: Vec<HyperlinkLine>; is_first_line: bool");
  ("AgentMarkdownCell", "/// Reply identity used for completion replacement and corrected copy ordering. pub(crate) interrupt; pub(crate) completed_item_id: Option<String>; pub(crate) file_environment: Option<crate::terminal_hyperlinks::FileEnvironment>; pub(crate) phase: Option<codex_protocol::models::MessagePhase>; markdown_source: String; copy_source: Option<String>; cwd: PathBuf; inline_visualization_context: Option<crate::inline_visualization::InlineVisualizationContext>; rendered_lines: Option<MarkdownRenderCache>; spoken_artifacts: bool; question_titles: Vec<std::ops::Range<usize>>");
  ("StreamingAgentTailCell", "lines: Vec<HyperlinkLine>; is_first_line: bool");
]

let hc_messages_display_strings = [
  "› ";
  "  ";
  "• ";
  "messages_tests.rs";
  "**";
  "<!-- -->";
  "\\n\\n";
]

(* history_cell/mod.rs: 408 lines *)
let hc_mod_fns = [
  "raw_lines_from_source";
  "plain_lines";
  "append_reasoning";
  "warning_entries";
  "warning_keys";
  "copy_source";
  "display_lines";
  "raw_lines";
  "image_path";
  "live_raw_lines";
  "display_hyperlink_lines";
  "compact_hyperlink_lines";
  "retained_hyperlink_lines";
  "is_pending_tool";
  "tool_call_labels";
  "activity_ids";
  "expanded_hyperlink_lines";
  "activity_disclosure";
  "display_lines_for_mode";
  "display_hyperlink_lines_for_mode";
  "scrollback_lines";
  "desired_height";
  "desired_height_for_mode";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "has_stable_transcript_height";
  "is_stream_continuation";
  "transcript_animation_tick";
  "render";
  "desired_height";
  "as_any";
  "as_any_mut";
]

let hc_mod_enums = [
  ("HistoryRenderMode", "");
]

let hc_mod_structs = []

let hc_mod_display_strings = [
  "statusline.d.ts";
  "DisplayMode";
  "standard";
  "raw";
  "Used by later layers of the TUI refresh stack.";
  "animation tick";
  "frozen";
]

(* history_cell/notices.rs: 512 lines *)
let hc_notices_fns = [
  "new";
  "display_lines";
  "raw_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "new_warning_event";
  "new_visible_warning_event";
  "new_server_version_warning";
  "new_safety_access_block_event";
  "new_cyber_policy_error_event";
  "message";
  "display_lines";
  "display_hyperlink_lines";
  "raw_lines";
  "transcript_hyperlink_lines";
  "new_deprecation_notice";
  "warning_entries";
  "live_raw_lines";
  "display_lines";
  "warning_keys";
  "transcript_lines";
  "raw_lines";
  "new_info_event";
  "display_lines";
  "raw_lines";
  "new_error_event";
  "new";
  "display_lines";
  "raw_lines";
  "transcript_animation_tick";
  "new";
  "with_next_action";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
]

let hc_notices_enums = []

let hc_notices_structs = [
  ("UpdateAvailableHistoryCell", "latest_version: String; update_action: Option<UpdateAction>");
  ("SafetyAccessBlockCell", "title: &'static str; pub(crate) explanation: Option<String>; body: &'static str; actions: &'static [(&'static str");
  ("DeprecationNoticeCell", "summary: String; details: Option<String>");
  ("ThreadRecapLoadingCell", "start_time: Instant; animations_enabled: bool");
  ("ThreadRecapHistoryCell", "recap: String; next_action: Option<String>");
]

let hc_notices_display_strings = [
  "Conversation recap";
  "Run ";
  " to update.";
  "See ";
  " for installation options.";
  "✨\\u{200A}";
  "Update available!";
  ",\n                format!(";
  ", self.latest_version).bold(),\n            ],\n            update_instruction,\n            ";
  ",\n            ";
  "Run {} to update.";
  "See https://github.com/openai/codex for installation options.";
  "),\n            Line::from(";
  "⚠ ";
  "  ";
  "Use /daemon to manage the local background server.";
  "Updating may interrupt active or queued work.";
  "),\n        details: PrefixedWrappedHistoryCell::new(Text::from(lines), ";
  ".set_style(style), ";
  "This content can't be shown";
  "We take extra caution with requests involving biological research and applications that could pose safety risks.";
  "Eligible researchers can apply for Trusted Access.";
  "Trusted Access";
  "Learn more";
  "If you’re doing authorized security work, apply for Daybreak to get broader access.";
  "Apply for Daybreak";
  "Daybreak is currently off. If you’re doing authorized security work, turn it on and try your request again.";
  "This model doesn’t support Daybreak Blue. You can switch models for authorized security work. Some limits still apply.";
  "Daybreak isn’t available for Astra. Some cybersecurity requests may still be limited.";
  ",\n            )],\n        ),\n        Notice::Enabled => (\n            ";
  ",\n            &[(";
  ", SAFETY_ACCESS_BLOCK_LEARN_MORE_URL)],\n        ),\n    };\n    SafetyAccessBlockCell {\n        title: ";
  ",\n        explanation: (notice == Notice::Apply)\n            .then(|| ";
  "ⓘ ";
  "  {label}: ";
  "Deprecation";
  "• ";
  "■ Conversation interrupted - use /feedback if something went wrong";
  "■ ";
  ".dim()),\n                ";
  ".into(),\n                ";
  ".bold(),\n                ";
  "Generating conversation recap...";
  "Next: ";
  "↳ ";
  "Recap: ";
  "Recap:";
  "Next: {action}";
]

(* history_cell/patches.rs: 445 lines *)
let hc_patches_fns = [
  "with_activity_id";
  "tool_call_labels";
  "activity_ids";
  "compact_hyperlink_lines";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new_patch_event";
  "new_patch_apply_failure";
  "tool_call_labels";
  "activity_ids";
  "compact_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "display_lines";
  "link_local_image";
  "tool_call_labels";
  "activity_ids";
  "image_path";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "image_preview";
  "saved_image_preview";
  "new_view_image_tool_call";
  "new_image_generation_call";
  "is_turn_output";
  "record";
  "take";
  "tool_call_labels";
  "display_lines";
  "display_hyperlink_lines";
  "compact_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "image_path";
]

let hc_patches_enums = []

let hc_patches_structs = [
  ("PatchHistoryCell", "activity_id: String; changes: Vec<FileUpdateChange>; cwd: PathBuf");
  ("PatchFailureCell", "activity_id: String; stderr: String");
  ("ViewImageHistoryCell", "activity_id: String; filename: String; path_label: String; local_path: Option<AbsolutePathBuf>; link: Option<TerminalHyperlink>");
  ("ImageGenerationHistoryCell", "pub(crate) id: String; failed: bool; lines: Vec<Line<'static>>; saved: bool; link: Option<FileLink>; saved_path: Option<AbsolutePathBuf>");
]

let hc_patches_display_strings = [
  "patches_tests.rs";
  "patch:{id}";
  "Edited {}";
  "Edited files";
  "A path/to/file.rs";
  "patch:{}";
  "patch-failure:{}";
  "Failed to apply patch";
  "✘ Failed to apply patch";
  "(error details unavailable)";
  "    ";
  "  └ ";
  "Viewed image ";
  "Viewed image {}";
  "• ";
  "• Viewed image ";
  "  ";
  "local";
  "image-view:{id}";
  "failed";
  "✗ ";
  "Image generation failed";
  "Generated Image:";
  "completed";
  "Saved to: ";
  "Generated image";
  "  Generated image";
]

(* history_cell/plans.rs: 399 lines *)
let hc_plans_fns = [
  "style_proposed_plan_line";
  "eq";
  "new";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "is_stream_continuation";
  "new_plan_update";
  "new_proposed_plan";
  "new_proposed_plan_stream";
  "render_lines";
  "copy_source";
  "display_lines";
  "display_hyperlink_lines";
  "retained_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "is_stream_continuation";
  "tool_call_labels";
  "activity_ids";
  "activity_disclosure";
  "compact_hyperlink_lines";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
]

let hc_plans_enums = []

let hc_plans_structs = [
  ("StreamingPlanTailCell", "lines: Vec<HyperlinkLine>; is_stream_continuation: bool");
  ("ProposedPlanCell", "plan_markdown: String; /// Session cwd used to keep local file-link display aligned with live streamed plan rendering. cwd:; rendered_lines: MarkdownRenderCache");
  ("ProposedPlanStreamCell", "lines: Vec<HyperlinkLine>; is_stream_continuation: bool");
  ("PlanUpdateCell", "activity_id: String; explanation: Option<String>; plan: Vec<PlanItemArg>");
]

let hc_plans_display_strings = [
  "plan:{}";
  "• ";
  "Proposed Plan";
  ")),\n            ];\n\n            let mut plan_lines = vec![HyperlinkLine::new(Line::from(";
  "(empty)";
  "  ";
  "plans_tests.rs";
  "Updated plan";
  "Updated Plan";
  " · {completed}/{total} complete";
  "✔ ";
  "□ ";
  ");\n            lines.push(clipped_line(\n                Line::from(vec![\n                    if index == 0 { ";
  " } else { ";
  "  └ (no steps provided)";
  "(no steps provided)";
  "  └ ";
  "    ";
]

(* history_cell/request_user_input.rs: 217 lines *)
let hc_request_user_input_fns = [
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "wrap_with_prefix";
  "split_request_user_input_answer";
]

let hc_request_user_input_enums = []

let hc_request_user_input_structs = [
  ("RequestUserInputResultCell", "pub(crate) questions: Vec<ToolRequestUserInputQuestion>; pub(crate) answers: HashMap<String; pub(crate) interrupted: bool");
]

let hc_request_user_input_display_strings = [
  ".dim(), ";
  ".into(), ";
  ".bold()];\n        header.push(format!(";
  ").dim());\n        if self.interrupted {\n            header.push(";
  "  • ";
  "    ";
  " (unanswered)";
  "••••••";
  "    answer: ";
  "            ";
  "    note: ";
  "          ";
  "interrupted with {unanswered} unanswered";
  "  ↳ ";
  "Questions {answered}/{total} answered";
  "(interrupted)";
  "answer: ******";
  "answer: {option}";
  "note: {note}";
  "(unanswered)";
  "user_note: <text>";
  "user_note: ";
  "request_user_input_tests.rs";
]

(* history_cell/search.rs: 190 lines *)
let hc_search_fns = [
  "web_search_action_detail";
  "web_search_detail";
  "new";
  "call_id";
  "update";
  "complete";
  "is_completed";
  "summary";
  "tool_call_labels";
  "display_lines";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "new_active_web_search_call";
  "new_web_search_call";
]

let hc_search_enums = []

let hc_search_structs = [
  ("WebSearchCell", "call_id: String; query: String; action: Option<WebSearchAction>; start_time: Instant; completed: bool; animations_enabled: bool");
]

let hc_search_display_strings = [
  "search_tests.rs";
  ", ";
  "'{pattern}' in {url}";
  "'{pattern}'";
  "Opened page";
  "Opened";
  "Opening page";
  "Opening";
  "Searched for";
  "Searched page";
  "Searching for";
  "Searching page";
  "Browsing the web";
  "Searched the web";
  "Searching the web";
  " for ";
  ".dim())\n        };\n        let mut line = Line::from(vec![bullet, ";
  "• ";
  "  ";
]

(* history_cell/separators.rs: 278 lines *)
let hc_separators_fns = [
  "from_turn_once";
  "new";
  "with_completed_at";
  "with_runtime_metrics";
  "display_label";
  "label";
  "display_lines";
  "raw_lines";
  "runtime_metrics_label";
  "format_duration_ms";
  "pluralize";
]

let hc_separators_enums = [
  ("CompletionBoundary", "Deferred | Untimed | Timed");
]

let hc_separators_structs = [
  ("FinalMessageSeparator", "pub(crate) turn_id: Option<String>; elapsed_seconds: Option<u64>; runtime_metrics: Option<RuntimeMetricsSummary>; completed_at: Option<DateTime<Local>>; display_date: NaiveDate; clock_format: ClockFormat");
]

let hc_separators_display_strings = [
  "<1s";
  "Worked for {elapsed}";
  "\n            } else if completed_at.year() == today.year() {\n                ";
  "\n            } else {\n                ";
  "\n            };\n            label_parts.push(format!(\n                ";
  " • ";
  "  ";
  "separators_tests.rs";
  "call";
  "calls";
  "Local tools: {} {calls} ({duration})";
  "Inference: {} {calls} ({duration})";
  "WebSocket: {} events send ({duration})";
  "Stream";
  "Streams";
  "event";
  "events";
  "Responses API overhead: {duration}";
  "Responses API inference: {duration}";
  "TTFT: {}";
  "TBT: {}";
  ")));\n    }\n    if parts.is_empty() {\n        None\n    } else {\n        Some(parts.join(";
]

(* history_cell/session.rs: 431 lines *)
let hc_session_fns = [
  "with_border_with_inner_width";
  "codex_title";
  "new";
  "display_lines";
  "display_hyperlink_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "display_lines";
  "raw_lines";
  "display_lines";
  "raw_lines";
  "fullscreen_session_lines";
  "compact_hyperlink_lines";
  "display_lines";
  "display_hyperlink_lines";
  "desired_height";
  "transcript_lines";
  "transcript_hyperlink_lines";
  "raw_lines";
  "is_session_history_prefix_cell";
  "new_session_info";
  "getting_started";
  "is_yolo_mode";
  "has_yolo_permissions";
  "display_lines";
  "live_raw_lines";
  "raw_lines";
  "transcript_lines";
  "new";
  "with_yolo_mode";
  "format_directory";
  "format_directory_inner";
  "reasoning_label";
  "display_lines";
  "raw_lines";
]

let hc_session_enums = []

let hc_session_structs = [
  ("TooltipHistoryCell", "tip: String; cwd: PathBuf");
  ("SessionHeaderHistoryCell", "version: &'static str; model: String; reasoning_effort: Option<ReasoningEffortConfig>; directory: PathBuf; yolo_mode: bool");
]

let hc_session_display_strings = [
  "╭{}╮";
  "│ ";
  ".repeat(content_width - used_width)).dim());\n        }\n        spans.push(Span::from(";
  ").dim());\n        out.push(Line::from(spans));\n    }\n\n    out.push(vec![format!(";
  ", ";
  ">_ ";
  "OpenAI Codex";
  " (v{version})";
  "  ";
  "Tip: {}";
  "keep local preferences separate while the legacy Config parameter is still required";
  "model changed:";
  "requested: {requested_model}";
  "used: {}";
  "  To get started, describe a task or try one of these commands:";
  "),\n        Line::from(vec![\n            ";
  ".into(),\n            ";
  ".dim(),\n        ]),\n        Line::from(vec![\n            ";
  ".to_string()\n            } else {\n                format!(";
  "     ";
  "  permissions: ";
  "YOLO mode";
  "OpenAI Codex (v{})";
  "model: {}{}";
  " {reasoning}";
  "directory: {}";
  "permissions: YOLO mode";
  "session_transcript_tests.rs";
]

(* history_cell/spoken_artifacts.rs: 164 lines *)
let hc_spoken_artifacts_fns = [
  "annotate_spoken_artifacts";
]

let hc_spoken_artifacts_enums = []

let hc_spoken_artifacts_structs = []

let hc_spoken_artifacts_display_strings = [
  "', '`']);\n            let candidate =\n                leading.trim_end_matches([')', ']', '}', '>', '\\'', '";
]

(* history_cell/startup_warnings.rs: 111 lines *)
let hc_startup_warnings_fns = [
  "new";
  "mcp";
  "warning_entries";
  "live_raw_lines";
  "display_lines";
  "warning_keys";
  "transcript_lines";
  "raw_lines";
]

let hc_startup_warnings_enums = []

let hc_startup_warnings_structs = [
  ("StartupWarningsCell", "pub(crate) messages: Vec<String>; pub(crate) other_sources: BTreeSet<String>; pub(crate) mcp_servers: BTreeSet<String>; pub(crate) mcp_details: BTreeMap<String; pub(crate) sign_in_servers: BTreeSet<String>; /// Whether diagnostics arrived before a session was attached. pub(crate) pending_header: bool");
]

let hc_startup_warnings_display_strings = [
  "Startup";
  "MCP · {server}";
  "MCP startup incomplete: {server}";
  "\\n\\n";
  "\\n\\nSign-in required.";
]

(* history_cell/warnings.rs: 106 lines *)
let hc_warnings_fns = [
  "warning_entries";
  "live_raw_lines";
  "display_lines";
  "transcript_lines";
  "raw_lines";
  "warning_keys";
  "warning_entries";
  "warning_count";
]

let hc_warnings_enums = [
  ("WarningId", "Message(String) | McpServer(String) | StatuslineDiscovery(uuid::Uuid)");
  ("WarningKey", "Message(&'a str) | McpServer(&'a str)");
]

let hc_warnings_structs = [
  ("WarningEntry", "pub(crate) id: WarningId; pub(crate) source: String; pub(crate) details: String");
  ("WarningHistoryCell", "pub(crate) server_version_notice: bool; pub(super) visible_in_transcript: bool; pub(super) key: String; pub(super) diagnostic: String; pub(super) details: PrefixedWrappedHistoryCell");
]

let hc_warnings_display_strings = [
  "\\n\\n";
  "Warning";
  "warnings_tests.rs";
]

(* chatwidget/activity_groups.rs: 61 lines *)
let chatwidget_activity_groups_fns = [
  "absorb_activity_detail";
  "prepend_active_exploration_history";
]

let chatwidget_activity_groups_enums = []

let chatwidget_activity_groups_structs = []

let chatwidget_activity_groups_consts = []

let chatwidget_activity_groups_strings = []

(* chatwidget/activity_presentation.rs: 39 lines *)
let chatwidget_activity_presentation_fns = [
  "active_activity_cell";
  "active_cell_owned_transcript_lines";
  "active_auxiliary_lines";
]

let chatwidget_activity_presentation_enums = []

let chatwidget_activity_presentation_structs = []

let chatwidget_activity_presentation_consts = []

let chatwidget_activity_presentation_strings = []

(* chatwidget/dynamic_activity.rs: 68 lines *)
let chatwidget_dynamic_activity_fns = [
  "on_dynamic_tool_item";
  "handle_dynamic_tool_item_now";
  "finish_pending_tools";
  "finish_mcp_calls";
]

let chatwidget_dynamic_activity_enums = []

let chatwidget_dynamic_activity_structs = []

let chatwidget_dynamic_activity_consts = []

let chatwidget_dynamic_activity_strings = []

