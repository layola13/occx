(* Misc areas (transcript_view/pets/recap/ui_tree/...) long tail (T7 stub-clearing, 2026-12-23 night).
   Upstream: codex-rs/tui/transcript_view/text.rs, ide_context/ipc.rs
   transcript_view/selection.rs
   external_agent_config_migration/mod.rs, tui/event_stream.rs
   terminal_capabilities/terminal_probe.rs
   transcript_view/search.rs, pets/model.rs
   pager_overlay/transcript.rs, dot/transport.rs
   transcript_view/select_mode.rs, transcript_view/input.rs
   ui_tree/render/text.rs, transcript_view/dot_navigation.rs
   transcript_view/layout.rs, config_panel/render.rs
   terminal_capabilities/keyboard_modes.rs
   transcript_view/disclosure.rs, pets/ambient.rs, recap/player.rs
   clipboard_copy/worker.rs, transcript_view/turn_details.rs
   pets/mod.rs, config_panel/mod.rs, recap/ocean/colony.rs
   transcript_view/select_mode/motion.rs, ui_tree/render.rs
   markdown_render/math/render.rs, ui_tree/render/prepare.rs
   keymap_setup/picker.rs, dot/irc.rs, keymap_setup/actions.rs
   recap/ocean/colony/curl.rs at 52baeae.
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

(* ---- transcript_view/text.rs (1481 upstream lines) ---- *)
(* Wrapped transcript text with source positions shared by painting a *)
(* nd selection.  Input lines with shared source provenance belong to *)
(*  the same logical line. Other input lines introduce hard breaks. D *)
(* isplay wrapping and synthetic controls never enter `text`. Layout  *)
(* offsets use `usize`; terminal coordi *)
module Transcript_view_text = struct
  let upstream_lines = 1481
  let constants : (string * string) list = []
  let enums = [
    ("DisclosureAnchor", [
       "Activity"; "Turn";
     ]);
  ]
  let structs = [
    ("TextLayout", [
       "blocks: std::sync::OnceLock<blocks::BlockIndex>"; "image: Option<std::sync::Arc<crate::transcript_image::TranscriptIma"; "tool_image: Option<Box<super::image_requests::Request>>"; "image_left_aligned: bool";
       "has_markdown_images: bool"; "inline_images: Vec<images::InlineImage>"; "embedded_images: Vec<(usize, u16, Arc<crate::transcript_image::TranscriptImag"; "dot_source: Option<Arc<dyn crate::history_cell::HistoryCell>>";
       "dot_frame: Option<crate::dot::irc::MessageFrame>"; "logical: Vec<LogicalLine>"; "text: String"; "rows: Vec<TextRow>";
       "mapping_bytes: usize"; "width: u16"; "separated: bool"; "disclosure: bool";
       "first_command: Option<(String, String)>"; "leading_blank_hidden: bool"; "disclosure_control: Option<DisclosureControl>";
     ]);
    ("DisclosureControl", [
       "anchor: DisclosureAnchor"; "label: String"; "row: usize";
     ]);
    ("TextRow", [
       "markdown_reply: Option<crate::style::ReplyColors>"; "visual: Option<Box<bidi::VisualRow>>"; "line: HyperlinkLine"; "source: Range<usize>";
       "line_end: Option<usize>"; "content_width: u16"; "first_column: usize"; "prefix_columns: usize";
       "marker_only: bool"; "tabs: tabs::TabStops";
     ]);
    ("TableCellHit", [
       "table: Arc<[&'static str]>"; "endpoint: TableEndpoint"; "line: Range<usize>";
     ]);
    ("TableEndpoint", [
       "cell: (usize, usize)"; "record_row: Option<usize>";
     ]);
  ]
  let functions_in_order = [
    "painted_line"; "display_row"; "is_header_row_with";
    "new"; "same_table"; "copy_block_ranges";
    "visible_plaintext"; "rewrap"; "for_search";
    "reflow"; "fenced_offsets"; "is_fenced_range";
    "with_disclosure_control"; "with_disclosure_control_at"; "with_turn_disclosure";
    "is_turn_disclosure"; "with_control"; "with_leading_separator";
    "without_leading_blank_row"; "with_leading_spacer"; "insert_presentation_row";
    "separator_after"; "logical_sources"; "table_cell_at";
    "table_cell_at_offset"; "table_cell_position"; "is_table_row";
    "table_selection_ranges"; "table_cell_on_row"; "table_word_fragments";
    "table_cell_pointer_range"; "copy_lines"; "from_dot_source";
    "into_dot_lines"; "with_dot_frame"; "text";
    "row_count"; "text_row_count"; "visible_image";
    "activity_content"; "disclosure_row"; "disclosure_columns";
    "render"; "position_at"; "visual_margin";
    "visual_hit"; "visual_selection"; "cursor_position_at";
    "first_cursor_position"; "is_cursor_position"; "after_cursor_grapheme";
    "reading_row"; "row_for_offset"; "column_for_offset";
    "column_for_offset_on_row"; "highlight"; "highlight_selection";
    "underline_agent_links"; "document_links"; "reader_link_at";
    "raw_link_at"; "row_links"; "visible_rows";
    "from_logical"; "table_cell_intersection"; "layout_line";
    "hard_wrap_line";
  ]
  let match_arms_in_order = [
    "DisclosureAnchor::Activity(offset)";
    "DisclosureAnchor::Turn";
    "DisclosureAnchor::Activity(_)";
    "Some(fragment)";
    "None";
    "LineWrapPolicy::Word";
    "LineWrapPolicy::UrlAware";
    "LineWrapPolicy::Hard";
    "Alignment::Left";
    "Alignment::Center";
    "Alignment::Right";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Code block";
    "Blockquote";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- ide_context/ipc.rs (1276 upstream lines) ---- *)
(* Private transport for fetching IDE context for TUI `/ide` support. *)
module Ide_context_ipc = struct
  let upstream_lines = 1276
  let constants = [
    ("IDE_CONTEXT_REQUEST_TIMEOUT", "Duration::from_secs(5)");
    ("MAX_IPC_FRAME_BYTES", "256 * 1024 * 1024");
    ("TUI_SOURCE_CLIENT_ID", "\"codex-tui\"");
    ("OPEN_IDE_HINT", "\"Open this project in VS Code or Cursor with the Codex extension active.\"");
    ("IDE_DID_NOT_PROVIDE_CONTEXT_HINT", "\"The IDE extension did not provide context.\"");
    ("KEEP_TRYING_HINT", "\"Codex will keep trying on future messages.\"");
  ]
  let enums = [
    ("IdeContextError", [
       "Connect"; "Send"; "Read"; "InvalidResponse";
       "ResponseTooLarge"; "RequestFailed"; "UnsupportedPlatform";
     ]);
  ]
  let structs = [
    ("UnixDeadlineStream", [
       "stream: std::os::unix::net::UnixStream"; "deadline: Instant";
     ]);
  ]
  let functions_in_order = [
    "user_facing_hint"; "prompt_skip_hint"; "hint_with_retry";
    "fetch_ide_context"; "primary_ipc_socket_path"; "legacy_ipc_socket_paths";
    "default_ipc_socket_path"; "fetch_ide_context_from_socket"; "fetch_ide_context_from_unix_socket_paths";
    "connect"; "new"; "set_deadline";
    "wait_for_ready"; "connect_unix_stream_before_deadline"; "unix_socket_addr";
    "set_fd_close_on_exec"; "set_fd_nonblocking"; "is_in_progress_connect_error";
    "socket_error"; "remaining_timeout"; "remaining_timeout_ms";
    "wait_for_fd_ready"; "read"; "write";
    "flush"; "validate_unix_socket_path"; "validate_unix_peer_owner";
    "ensure_peer_uid_matches_current_user"; "connect_stream"; "answer_unsupported_request";
    "fetch_ide_context_from_stream"; "write_ide_context_request"; "write_frame";
    "read_frame"; "read_exact_before_deadline"; "read_response_frame";
    "ensure_deadline_not_expired"; "timeout_error"; "deadline_timeout_io_error";
    "permission_denied_io_error"; "extract_ide_context"; "ensure_success_response";
    "test_deadline"; "write_ide_context_response"; "spawn_ide_context_server";
    "fetch_test_ide_context"; "assert_listener_unused"; "primary_ipc_socket_path_uses_codex_home";
    "fetch_ide_context_prefers_primary_socket"; "fetch_ide_context_falls_back_to_legacy_socket"; "fetch_ide_context_falls_back_to_uid_zero_legacy_socket";
    "fetch_ide_context_falls_back_to_pre_migration_uid_zero_legacy_socket"; "fetch_ide_context_does_not_fall_back_after_primary_timeout"; "fetch_ide_context_does_not_fall_back_after_primary_protocol_error";
    "unix_deadline_stream_uses_remaining_deadline_for_blocking_reads"; "validate_unix_socket_path_rejects_unsafe_parent_directory"; "fetch_ide_context_uses_unregistered_request_route";
  ]
  let match_arms_in_order = [
    "IdeContextError::Connect(_)";
    "IdeContextError::RequestFailed(_)";
    "IdeContextError::ResponseTooLarge";
    "IdeContextError::Send(_)";
    "IdeContextError::Read(_) | IdeContextError::InvalidResponse(_)";
    "IdeContextError::InvalidResponse(_)";
    "IdeContextError::Read(_)";
    "Ok(connected)";
    "Err(err)";
    "result";
    "Ok(0)";
    "Ok(bytes_read)";
    "Err(error)";
    "Some(\"response\")";
    "Some(\"broadcast\")";
    "Some(\"client-discovery-request\")";
    "Some(\"client-discovery-response\")";
    "Some(\"request\")";
    "Some(other)";
    "None";
    "Some(\"success\")";
    "Some(\"error\")";
    "Ok(request)";
    "Ok(_)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Open this project in VS Code or Cursor with the Codex extension active.";
    "The IDE extension did not provide context.";
    "Codex will keep trying on future messages.";
    "failed to connect to IDE context provider: {0}";
    "failed to request IDE context: {0}";
    "failed to read IDE context: {0}";
    "invalid IDE context response: {0}";
    "IDE context response exceeded maximum size";
    "IDE context request failed";
    "IDE context is not supported on this platform";
    "{IDE_DID_NOT_PROVIDE_CONTEXT_HINT} Try /ide again.";
    "The selected IDE context is too large. Clear any large selection in your IDE and try /ide again.";
    "Codex could not request IDE context. Try /ide again.";
    "Codex could not read IDE context. Try /ide again.";
    "The selected IDE context is too large. Clear any large selection in your IDE.";
    "Codex timed out waiting for IDE context. It will keep trying on future messages.";
    "The IDE connection changed while Codex was requesting context.";
    "The IDE extension did not answer in time.";
    "The connected IDE extension is not compatible with this IDE context request.";
    "The connected IDE client does not support IDE context requests.";
    "Codex lost the IDE connection while requesting context.";
    "Codex received an unexpected IDE context response.";
    "Codex could not read IDE context.";
    "\\.\\pipe\\codex-ipc";
    "no IDE IPC socket paths were available";
    "IDE IPC connection exhausted the request deadline: {err}";
    "IDE context Unix socket path contains a nul byte";
    "IDE context Unix socket path is too long";
    "IDE context Unix socket address is too long";
    "invalid socket error length";
    "invalid IDE context Unix socket";
    "IDE context socket has no parent directory";
    "IDE context socket directory is not owned by the current user";
    "IDE context socket directory is writable by other users";
    "IDE context socket is not owned by the current user";
    "invalid peer credential length";
    "IDE context provider is not owned by the current user";
    "requestId";
    "resultType";
    "sourceClientId";
    "workspaceRoot";
    "invalid IDE context JSON message: {err}";
    "IDE context payload exceeds u32 length";
    "invalid JSON payload: {err}";
    "failed to fill whole IDE context frame";
    "canHandle";
    "unexpected IDE context message type: {other}";
    "IDE context message did not include a type";
    "timed out waiting for IDE context";
    "ideContext";
    "ide-context response did not include result.ideContext";
    "unknown error";
    "response did not include a success or error resultType";
    "handledByClientId";
    "activeFile";
    "fsPath";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/selection.rs (1201 upstream lines) ---- *)
(* Selection freezes entry order and displayed revisions while canoni *)
(* cal history keeps advancing. The snapshot shares cell ownership; o *)
(* nly visible and selected text layouts are pinned. *)
module Transcript_view_selection = struct
  let upstream_lines = 1201
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("PendingCopy", [
       "id: u64"; "start: Anchor"; "end: Anchor"; "position: Position";
       "detailed: bool"; "follow: bool"; "clear_selection: bool"; "characters: usize";
     ]);
    ("TableSelection", [
       "anchor: TableCellHit"; "head: Option<TableEndpoint>"; "keyboard_text: bool"; "ranges: Vec<Range<usize>>";
     ]);
    ("Selection", [
       "pending_copy: Option<PendingCopy>"; "primary_owner: Option<Arc<()>>"; "snapshot: ViewSnapshot"; "start: Anchor";
       "end: Anchor"; "dragging: bool"; "moved: bool"; "moved_vertically: bool";
       "pointer_origin_row: u16"; "origin_margin: Option<ratatui::layout::Alignment>"; "resume_on_empty: bool"; "pointer: Option<ScreenPosition>";
       "mouse_endpoints: Option<(Anchor, Anchor)>"; "pressed_link: Option<crate::terminal_hyperlinks::ReaderLink>"; "origin: (Anchor, Anchor)"; "table_cell: Option<TableSelection>";
       "unit: SelectionUnit"; "preferred_column: Option<u16>";
     ]);
  ]
  let functions_in_order = [
    "rectangle_rows"; "bounds"; "drag";
    "keyboard"; "clear_table_cell_scope"; "set_keyboard_range";
    "set_keyboard_block_range"; "set_keyboard_table_range"; "set_keyboard_marked_range";
    "include_swept_glyphs"; "unit"; "has_table_scope";
    "select_copy_range"; "begin_selection"; "end_selection";
    "extend_selection"; "has_selection_range"; "selected_ranges";
    "table_selection"; "selected_text"; "publish_primary";
    "cancel_primary"; "selected_copy_lines"; "copy_selected_text_with";
    "copy_action"; "follow_pending_copy"; "finish_copy";
    "has_pending_latest_selection"; "end_drag"; "selection_key";
    "tick_selection"; "normalize_selection"; "render_selection";
    "hit_test"; "hold_position"; "pin_selection_range";
    "move_selection_endpoint";
  ]
  let match_arms_in_order = [
    "Some(table) if table.head.is_some()";
    "Some(table)";
    "None";
    "Ok(crate::clipboard_copy::CopyStatus::Confirmed)";
    "Ok(crate::clipboard_copy::CopyStatus::Pending(id))";
    "| Err(_)";
    "| ViewAction::CopyAndFollow(text)";
    "ViewAction::Dot(_)";
    "| ViewAction::OpenDocument(_)";
    "CopyFormat::PlainText";
    "CopyFormat::Markdown";
    "CopyFormat::MarkdownSelection(source)";
    "KeyCode::Up | KeyCode::Down";
    "KeyCode::Left";
    "KeyCode::Right";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Up"; "Down"; "Left"; "Right";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- external_agent_config_migration/mod.rs (1165 upstream lines) ---- *)
module External_agent_config_migration_mod = struct
  let upstream_lines = 1165
  let constants : (string * string) list = []
  let enums = [
    ("ExternalAgentConfigMigrationOutcome", [
       "Proceed"; "Skip";
     ]);
    ("FocusArea", [
       "Items"; "Actions";
     ]);
    ("ActionMenuOption", [
       "Proceed"; "Customize"; "Skip"; "Back";
     ]);
    ("MigrationView", [
       "Summary"; "Customize";
     ]);
    ("RenderLineKind", [
       "Section"; "Item"; "ItemDetail";
     ]);
  ]
  let structs = [
    ("MigrationSelection", [
       "item: ExternalAgentConfigMigrationItem"; "enabled: bool";
     ]);
    ("RenderLineEntry", [
       "item_idx: Option<usize>"; "kind: RenderLineKind"; "line: Line<'static>";
     ]);
    ("ExternalAgentConfigMigrationScreen", [
       "request_frame: FrameRequester"; "items: Vec<MigrationSelection>"; "groups: Vec<ExternalAgentConfigMigrationGroupModel>"; "view: MigrationView";
       "selected_item_idx: Option<usize>"; "scroll_top: usize"; "focus: FocusArea"; "highlighted_action: ActionMenuOption";
       "done: bool"; "outcome: ExternalAgentConfigMigrationOutcome"; "error: Option<String>";
     ]);
  ]
  let functions_in_order = [
    "label"; "run_external_agent_config_migration_prompt"; "proceed_enabled";
    "first_available_action"; "last_available_action"; "previous_available_action";
    "next_available_action"; "available_actions"; "normalize_highlighted_action";
    "display_description"; "reformat_description"; "new";
    "plugin_detail_lines"; "is_done"; "outcome";
    "finish_with"; "proceed"; "skip";
    "selected_items"; "selected_count"; "group_selection_marker";
    "set_all_enabled"; "toggle_selected_item"; "customize";
    "back_to_summary"; "move_up"; "move_down";
    "confirm_selection"; "handle_key"; "select_numbered_action";
    "ensure_selected_item_visible"; "render_line_count"; "selected_render_line_index";
    "section_title"; "build_render_lines"; "build_summary_render_lines";
    "build_customize_render_lines"; "is_ctrl_exit_combo";
  ]
  let match_arms_in_order = [
    "Self::Proceed";
    "Self::Customize";
    "Self::Skip";
    "Self::Back";
    "TuiEvent::Key(key_event)";
    "TuiEvent::Paste(_) | TuiEvent::FocusLost | TuiEvent::Mouse(_)";
    "Some(action)";
    "None";
    "MigrationView::Summary";
    "MigrationView::Customize";
    "FocusArea::Items";
    "Some(0)";
    "Some(idx)";
    "FocusArea::Actions";
    "ActionMenuOption::Proceed";
    "ActionMenuOption::Customize";
    "ActionMenuOption::Skip";
    "ActionMenuOption::Back";
    "KeyCode::Up | KeyCode::Char('k')";
    "KeyCode::Down | KeyCode::Char('j')";
    "KeyCode::Enter";
    "KeyCode::Esc";
    "Some(cwd)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Up"; "Char"; "Down"; "Enter";
    "Esc";
  ]
  let wording = [
    "Import selected";
    "Customize selection";
    "Cancel";
    "Review selection";
    "failed to draw config migration prompt: {err}";
    "Migrate";
    "Import {rest}";
    "Import";
    "Import skills from";
    "Import enabled plugins from";
    "Import enabled plugins from {}";
    "• +{hidden_marketplace_count} more marketplaces";
    "Current project:";
    "Home";
    "Importing: none";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- tui/event_stream.rs (1163 upstream lines) ---- *)
(* Event stream plumbing for the TUI.  - [`EventBroker`] holds the sh *)
(* ared crossterm stream so multiple callers reuse the same   input s *)
(* ource and can drop/recreate it on pause/resume without rebuilding  *)
(* consumers. - [`TuiEventStream`] wraps a draw event subscription pl *)
(* us the shared [`EventBroker`] and ma *)
module Tui_event_stream = struct
  let upstream_lines = 1163
  let constants = [
    ("SUSPEND_TIMEOUT_MESSAGE", "\"Press Ctrl+Z to retry. Timed out waiting for terminal color reports.\"");
    ("MAX_DRAG_REPORTS_PER_POLL", "64");
  ]
  let enums = [
    ("TerminalInput", [
       "Event"; "SelectMention";
     ]);
    ("EventBrokerState", [
       "Paused"; "Start"; "Running";
     ]);
  ]
  let structs = [
    ("EventBroker", [
       "state: Mutex<BrokerInput<S>>"; "resume_events_tx: watch::Sender<()>"; "suspend_handoff_timed_out: AtomicBool"; "size_monitor: Option<SizeMonitor>";
     ]);
    ("BrokerInput", [
       "source: EventBrokerState<S>"; "palette: Option<PaletteSource>"; "lookahead: Lookahead"; "pending_input: VecDeque<TerminalInput<Event>>";
       "drain_failed: bool";
     ]);
    ("CrosstermEventSource", [
       "events: crossterm::event::EventStream"; "events: super::windows_key_sequence::WindowsKeySequence<crossterm::e";
     ]);
    ("TuiEventStream", [
       "broker: Arc<EventBroker<S>>"; "draw_stream: BroadcastStream<()>"; "resume_stream: WatchStream<()>"; "terminal_focused: Arc<AtomicBool>";
       "poll_draw_first: bool"; "dialog_status: crate::terminal_program_status::DialogStatus"; "coalesce_divider_drags: bool"; "suspend_context: crate::tui::job_control::SuspendContext";
       "alt_screen_active: Arc<AtomicBool>";
     ]);
  ]
  let functions_in_order = [
    "poll_next"; "discard_lookahead"; "active";
    "active_event_source_mut"; "new"; "pause_events";
    "pause_for_input_drain"; "pause"; "pause_for_handoff";
    "drain_transition_input"; "resume_events"; "resume_events_rx";
    "has_pending_windows_input"; "take_suspend_timeout_message"; "wait_for_exit_reports";
    "enable_palette_source"; "default"; "should_forward_mouse";
    "is_left_drag"; "wait_for_cancel"; "wait_for_selection_escape";
    "wait_for_cancel_key"; "poll_crossterm_event"; "next_event";
    "poll_draw_event"; "map_crossterm_event"; "poll_input";
  ]
  let match_arms_in_order = [
    "EventBrokerState::Paused";
    "EventBrokerState::Start";
    "EventBrokerState::Running(events)";
    "EventBrokerState::Paused | EventBrokerState::Start";
    "Some(mut palette)";
    "None";
    "TerminalInput::Event(Event::Key(key))";
    "TerminalInput::Event(Event::Mouse(mouse))";
    "TerminalInput::Event(Event::Paste(_)) | TerminalInput::SelectMention";
    "(Some(TerminalInput::Event(Event::Resize(..))), Event::Resize(..))";
    "(Some(TerminalInput::Event(Event::Mouse(prev))), Event::Mouse(next))";
    "Some(events)";
    "Poll::Ready(Some(()))";
    "Poll::Ready(None)";
    "Poll::Pending";
    "Poll::Ready(next)";
    "Poll::Ready(Some(Ok(mut event)))";
    "Poll::Ready(Some(Ok(next))) if is_left_drag(&next)";
    "boundary";
    "Poll::Ready(Some(Err(_))) | Poll::Ready(None)";
    "| Poll::Ready(Some(Err(BroadcastStreamRecvError::Lagged(_))))";
    "Event::Key(key_event)";
    "Event::Resize(width, height)";
    "Event::CellSize(_, _)";
    "Event::Paste(pasted)";
    "Event::FocusGained";
    "Event::FocusLost";
    "Event::Mouse(mouse)";
    "TerminalInput::Event(event)";
    "TerminalInput::SelectMention";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Enter"; "Tab";
  ]
  let wording = [
    "Press Ctrl+Z to retry. Timed out waiting for terminal color reports.";
    "failed to suspend TUI process";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- terminal_capabilities/terminal_probe.rs (1076 upstream lines) ---- *)
(* Short, best-effort terminal response probes for TUI startup, resum *)
(* e, and exit.  Crossterm's public helpers wait up to two seconds fo *)
(* r terminal responses. That is too long for TUI startup and resume, *)
(*  where unsupported terminals should simply fall back to conservati *)
(* ve defaults. This module sends the s *)
module Terminal_capabilities_terminal_probe = struct
  let upstream_lines = 1076
  let constants = [
    ("DEFAULT_TIMEOUT", "Duration::from_millis( 250)");
    ("MAX_TERMINAL_PROBE_BYTES", "1024");
    ("MAX_STARTUP_PROBE_BYTES", "64 * 1024");
    ("MAX_TERMINAL_CSI_BYTES", "64");
    ("DA1_SUPPORTED", "AtomicBool::new(false)");
  ]
  let enums = [
    ("StartupKeyboardEnhancementProbe", [
       "Query"; "Skip";
     ]);
    ("KeyboardProbeState", [
       "Pending"; "UnsupportedFallback"; "Supported"; "SupportedAndFallback";
     ]);
  ]
  let structs = [
    ("DefaultColors", [
       "fg: (u8, u8, u8)"; "bg: (u8, u8, u8)";
     ]);
    ("StartupProbe", [
       "implicit_bidi: Option<bool>"; "alternate_scroll_enabled: Option<bool>"; "cursor_position: Option<Position>"; "default_colors: Option<DefaultColors>";
       "keyboard_enhancement_supported: Option<bool>"; "prefer_inline_screen: Option<bool>"; "kitty_graphics: bool";
     ]);
    ("Tty", [
       "reader: File"; "writer: File"; "original_flags: libc::c_int";
     ]);
  ]
  let functions_in_order = [
    "prepare_framed_paste"; "alternate_scroll_report"; "find_device_status";
    "da1_supported"; "open"; "new";
    "write_all"; "read_available"; "poll_readable";
    "drop"; "dup_file"; "default_colors";
    "cursor_position"; "wait_for_exit_reports"; "startup";
    "read_until"; "read_startup_probe"; "update_startup_probe";
    "startup_probe_complete"; "finish_startup_probe"; "parse_cursor_position";
    "parse_keyboard_enhancement_support"; "find_keyboard_flags"; "find_primary_device_attributes";
    "find_all_subslices";
  ]
  let match_arms_in_order = [
    "(Ok(reader), Ok(writer))";
    "(reader, writer)";
    "(Some(reader_err), Some(writer_err))";
    "(Some(reader_err), None)";
    "(None, Some(writer_err))";
    "(None, None)";
    "KeyboardProbeState::SupportedAndFallback";
    "KeyboardProbeState::Supported";
    "KeyboardProbeState::UnsupportedFallback";
    "KeyboardProbeState::Pending";
    "(true, true)";
    "(true, false)";
    "(false, true)";
    "(false, false)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "\\x1b[?1007;1$y";
    "\\x1b[?1007;3$y";
    "\\x1b[?1007;0$y";
    "\\x1b[?1007;2$y";
    "\\x1b[?1007;4$y";
    "\\x1b[0n";
    "\\x1b[3n";
    "unknown stdio duplicate error";
    "failed to duplicate stdio ({stdio_err}) or open /dev/tty reader ({fallback_err})";
    "failed to duplicate stdio ({stdio_err}) or open /dev/tty writer ({fallback_err})";
    "\\x1B[6n";
    "\\x1b[c";
    "\\x1b[5n";
    "\\x1b[?";
    "no terminal exit reply";
    "\\x1B[?u";
    "\\x1B[8$p";
    "\\x1B[?1007$p";
    "\\x1b_Gi=31,s=1,v=1,a=q,t=d,f=24;AAAA\\x1b\\";
    "\\x1B[c\\x1B[6n";
    "\\x1B[>c";
    "\\x1B[";
    "\\x1B[?";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/search.rs (1062 upstream lines) ---- *)
(* Incremental literal search over full transcript content, independe *)
(* nt of collapsed display.  Search retains one match and one entry b *)
(* eing scanned. Each frame examines a bounded text chunk; reaching t *)
(* he oldest loaded entry asks the app's existing history pager to co *)
(* ntinue. The pager owns loading and f *)
module Transcript_view_search = struct
  let upstream_lines = 1062
  let constants = [
    ("QUERY_BYTES", "4096");
    ("SCAN_BYTES", "16 * 1024");
    ("ENTRIES_PER_FRAME", "8");
  ]
  let enums = [
    ("Direction", [
       "Older"; "Newer";
     ]);
    ("Progress", [
       "Idle"; "Restart"; "Scanning"; "AwaitingHistory";
       "Found"; "Exhausted";
     ]);
    ("SearchMode", [
       "Closed"; "Editing"; "Reading";
     ]);
  ]
  let structs = [
    ("Cursor", [
       "anchor: Anchor"; "direction: Direction";
     ]);
    ("Match", [
       "anchor: Anchor"; "end: usize"; "layout: Arc<TextLayout>";
     ]);
    ("SavedSelectSearch", [
       "query: String"; "current: Option<Match>"; "progress: Progress"; "page_start: Option<EntryKey>";
     ]);
    ("Search", [
       "mode: SearchMode"; "editor: TextArea"; "folded_query: String"; "saved_position: Position";
       "saved_snapshot: Option<ViewSnapshot>"; "saved_detailed: bool"; "current: Option<Match>"; "saved_select: Option<SavedSelectSearch>";
       "progress: Progress"; "scanning_layout: Option<(EntryKey, Arc<TextLayout>)>"; "page_start: Option<EntryKey>"; "query_truncated: bool";
       "live: Option<Arc<TextLayout>>"; "live_key: Option<(u16, ActiveCellTranscriptKey)>";
     ]);
  ]
  let functions_in_order = [
    "default"; "begin_search"; "set_keymap_bindings";
    "is_search_editing"; "handle_search_key"; "retain_search_origin";
    "cancel_search"; "accept_search_into_select_mode"; "restore_select_search_origin";
    "cancel_pending_select_search"; "repeat_select_search"; "close_search_after_select_mode";
    "pin_current_search_match"; "paste_search"; "restart_search";
    "refresh_dot_find"; "invalidate_live_search"; "invalidate_held_search";
    "prepare_width"; "restore_saved_select_search"; "advance_search";
    "history_loaded"; "history_page_loaded"; "render_search";
    "next_search_match"; "start_search_scan"; "advance_search_cursor";
    "match_layout"; "match_anchor"; "is_active";
    "is_reading"; "has_active_query"; "needs_history";
    "allows_viewport_paging"; "query_changed"; "restore_saved_select";
    "scan_window"; "find_literal";
  ]
  let match_arms_in_order = [
    "(KeyCode::Esc, _) if self.search.is_reading()";
    "(KeyCode::Esc, _) | (KeyCode::Char('c'), KeyModifiers::CONTROL)";
    "(KeyCode::Enter, _) if self.search.is_reading()";
    "(KeyCode::Enter, KeyModifiers::NONE)";
    "Progress::Exhausted";
    "_ if self.search.current.is_some()";
    "(KeyCode::Char('n'), KeyModifiers::CONTROL)";
    "(KeyCode::Char('p'), KeyModifiers::CONTROL)";
    "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE)";
    "_ if JumpTarget::from_key(key).is_some() || self.search.is_reading()";
    "Direction::Older";
    "Direction::Newer";
    "Some(index)";
    "None";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Char"; "Enter"; "PageUp";
    "PageDown";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- pets/model.rs (1030 upstream lines) ---- *)
(* Pet manifest loading and normalization.  This module converts seve *)
(* ral user-facing selectors into one normalized in-memory `Pet`: bui *)
(* lt-in catalog ids, custom pet ids under CODEX_HOME, legacy avatar  *)
(* directories, and explicit filesystem paths used by tests or local  *)
(* iteration.  The key invariant is tha *)
module Pets_model = struct
  let upstream_lines = 1030
  let constants = [
    ("MAX_PET_FRAMES", "256");
    ("MAX_ANIMATION_FPS", "60.0");
    ("CUSTOM_PET_PREFIX", "\"custom:\"");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("AnimationFrame", [
       "sprite_index: usize"; "duration: Duration";
     ]);
    ("Animation", [
       "frames: Vec<AnimationFrame>"; "loop_start: Option<usize>"; "fallback: String";
     ]);
    ("Pet", [
       "id: String"; "display_name: String"; "description: String"; "spritesheet_path: PathBuf";
       "frame_width: u32"; "frame_height: u32"; "columns: u32"; "rows: u32";
       "frame_count: usize"; "animations: HashMap<String, Animation>";
     ]);
    ("PetFile", [
       "id: Option<String>"; "display_name: Option<String>"; "description: Option<String>"; "spritesheet_path: Option<String>";
       "frame: Option<FrameSpec>"; "animations: HashMap<String, AnimationSpec>";
     ]);
    ("FrameSpec", [
       "width: u32"; "height: u32"; "columns: u32"; "rows: u32";
     ]);
    ("AnimationSpec", [
       "frames: Vec<usize>"; "fps: Option<f64>"; "loop_animation: Option<bool>"; "fallback: String";
     ]);
  ]
  let functions_in_order = [
    "total_duration"; "load_with_codex_home"; "frame_count";
    "frame_cache_key"; "default"; "custom_pet_selector";
    "load_builtin_pet"; "load_custom_pet"; "load_pet_path";
    "load_pet_manifest"; "resolve_spritesheet_path"; "validate_app_spritesheet_dimensions";
    "validate_frame_spec"; "custom_pet_cache_id"; "path_like";
    "expand_path"; "load_animations"; "validate_animation_indices";
    "default_frame_count"; "with_default_animations"; "idle_animation";
    "app_state_animation"; "settle_into_idle";
  ]
  let match_arms_in_order = [
    "Some(fps)";
    "None";
    "\"running\" | \"waiting\" | \"failed\"";
    "\"review\"";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "read {}";
    "displayName";
    "spritesheetPath";
    "CODEX_HOME is not available";
    "missing spritesheet {}";
    "unknown pet {value}";
    "pet path {}";
    "pet json path has no containing directory";
    "resolve {}";
    "missing pet.json or avatar.json in {}";
    "parse {}";
    "spritesheet path must stay inside {}";
    "spritesheet must be {}x{} pixels";
    "pet frame dimensions and grid counts must be non-zero";
    "pet frame grid width overflow";
    "pet frame grid height overflow";
    "pet frame count overflow";
    "pet frame count does not fit usize";
    "pet frame count {frame_count} exceeds maximum {MAX_PET_FRAMES}";
    "HOME";
    "HOME is not set";
    "animation {name} must include at least one frame";
    "animation {name} references sprite index {sprite_index}, but pet has {frame_count} frames";
    "animation {name} fps must be finite and between 0 and {MAX_ANIMATION_FPS}, got {fps}";
    "animation {name} references sprite index {}, but pet has {frame_count} frames";
    "animation {name} fallback {} does not exist";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- pager_overlay/transcript.rs (917 upstream lines) ---- *)
(* Standalone transcript chrome around the same viewport used by the  *)
(* main conversation.  Inline Ctrl+T and the resume preview own their *)
(*  cells here. The viewport exclusively owns scrolling, wrapped layo *)
(* uts, selection, search and the live tail. *)
module Pager_overlay_transcript = struct
  let upstream_lines = 917
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("TranscriptOverlay", [
       "view: Box<TranscriptView>"; "motion: MotionMode"; "cells: Vec<Arc<dyn HistoryCell>>"; "keymap: PagerKeymap";
       "highlight_cell: Option<usize>"; "pending_highlight: Option<usize>"; "content_area: Rect"; "scroll_layout_current: bool";
       "cursor: Option<(u16, u16)>"; "notice: Option<String>"; "pending_notice_id: Option<u64>"; "dot_panel: DotPanel";
       "dot_action: Option<crate::dot::MessageAction>"; "pending_thread_link: Option<codex_protocol::ThreadId>"; "browsing_footer: Option<Line<'static>>"; "find_transcript: Vec<crate::key_hint::KeyBinding>";
       "select_transcript: Vec<crate::key_hint::KeyBinding>"; "pending_follow_close: Option<(u64, bool)>"; "pending_select_mode: bool"; "is_done: bool";
     ]);
    ("DotPanel", [
       "room: Rect"; "replies: Rect"; "composer: Rect";
     ]);
  ]
  let functions_in_order = [
    "set_keymap_bindings"; "bookmark"; "restore_bookmark";
    "set_presentation"; "is_detailed"; "sync_cloud_preview";
    "new"; "render_body"; "render";
    "paint"; "draw"; "can_scroll_without_refresh";
    "handle_event"; "prepare_event"; "handle_input";
    "is_done"; "dot_tail_is_visible"; "is_scrolled_to_bottom";
    "begin_search"; "begin_select_mode"; "is_search_editing";
    "is_select_mode"; "owns_interaction_key"; "has_active_interaction";
    "pending_follow_id"; "needs_history"; "history_state";
    "set_history_state"; "finish_history_page"; "update_history";
    "should_load_older"; "should_load_from_start"; "insert_cell";
    "prepend"; "insert_history_page"; "dot_view";
    "dot_cells"; "focus_dot_message_at"; "dot_composer_focused";
    "is_dot_exchange"; "reply_footer_height"; "reply_panel_height";
    "replace_dot_exchange"; "has_same_cells"; "replace_cells";
    "replace_projection"; "regroup_stream"; "regroup_cells";
    "absorb_tail_into_live"; "consolidate_cells"; "sync_live_tail";
    "sync_search_live_tail"; "set_highlight_cell"; "scroll";
    "handle_key"; "navigate_pager"; "cancel_pending_jump";
    "finish_select_follow"; "apply_action"; "show_copy_notice";
    "finish_pending_copy"; "render_hints";
  ]
  let match_arms_in_order = [
    "TuiEvent::Key(key) if self.keymap.scroll_up.is_pressed(*key)";
    "TuiEvent::Key(key) if self.keymap.scroll_down.is_pressed(*key)";
    "TuiEvent::Key(key)";
    "TuiEvent::Mouse(mut mouse)";
    "TuiEvent::Paste(text)";
    "| TuiEvent::FocusLost";
    "Ok(crate::clipboard_copy::CopyStatus::Confirmed)";
    "Ok(crate::clipboard_copy::CopyStatus::Pending(id))";
    "| Err(_)";
    "Ok(status)";
    "Err(error)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Char"; "Right"; "Enter";
  ]
  let wording = [
    "/ T R A N S C R I P T";
    "Replies · Esc back";
    "Could not open link: {error}";
    "Copy failed: {error}";
    "browse prompts";
    "to edit next";
    "to edit message";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- dot/transport.rs (899 upstream lines) ---- *)
(* Read and write the signed-in user's primary Dot messaging room. Ro *)
(* om messages have independent identities from app-server turns. Ret *)
(* rying one send must reuse its request ID, even if the previous res *)
(* ponse was lost. HTTP room receipts include unread members; only re *)
(* ceipts with a cursor enter live stat *)
module Dot_transport = struct
  let upstream_lines = 899
  let constants = [
    ("MESSAGE_PAGE_SIZE", "20");
  ]
  let enums = [
    ("ReactionDelivery", [
       "Confirmed"; "Unconfirmed";
     ]);
    ("Attachment", [
       "File"; "Thread"; "Automation"; "Other";
     ]);
    ("Viewer", [
       "Personal"; "Workspace";
     ]);
  ]
  let structs = [
    ("Profile", [
       "id: String"; "display_name: String"; "messaging_room_id: String";
     ]);
    ("Member", [
       "account_user_id: String"; "aeon_id: Option<String>";
     ]);
    ("Receipt", [
       "account_user_id: String"; "last_read_at: DateTime<Utc>"; "read_cursor_updated_at: Option<DateTime<Utc>>";
     ]);
    ("RoomReceipt", [
       "account_user_id: String"; "last_read_at: Option<DateTime<Utc>>"; "read_cursor_updated_at: Option<DateTime<Utc>>";
     ]);
    ("Room", [
       "id: String"; "aeon_id: String"; "membership_status: Option<String>"; "members: Vec<Member>";
       "read_receipts: Vec<RoomReceipt>"; "last_read_at: Option<DateTime<Utc>>";
     ]);
    ("Content", [
       "text: Option<String>"; "attachments: Vec<Attachment>";
     ]);
    ("FileInfo", [
       "mime_type: Option<String>"; "name: Option<String>";
     ]);
    ("ReplyTo", [
       "composer_author: Option<String>"; "composer_root: Option<String>"; "message_id: String"; "message: Option<ReplyPreview>";
     ]);
    ("ReplyPreview", [
       "account_user_id: Option<String>"; "content: Option<Content>"; "updated_at: Option<DateTime<Utc>>"; "deleted_at: Option<DateTime<Utc>>";
     ]);
    ("Message", [
       "reply_to: Option<ReplyTo>"; "reply_root_message_id: Option<String>"; "id: String"; "created_at: DateTime<Utc>";
       "updated_at: Option<DateTime<Utc>>"; "role: String"; "account_user_id: Option<String>"; "request_id: Option<String>";
       "content: Content"; "deleted_at: Option<DateTime<Utc>>"; "reactions: Option<std::collections::BTreeMap<String, String>>";
     ]);
    ("Page", [
       "items: Vec<Message>"; "prev_cursor: Option<String>"; "next_cursor: Option<String>";
     ]);
    ("Snapshot", [
       "viewer: String"; "dot_member: String"; "receipt: Option<Receipt>"; "viewer_read: Option<DateTime<Utc>>";
       "page: Page";
     ]);
    ("Client", [
       "connector: codex_websocket_client::WebSocketConnector"; "http: RouteAwareClientPool"; "downloads: RouteAwareClientPool"; "base: String";
       "auth_config: codex_login::AuthConfig"; "auth: CodexAuth"; "viewer: Arc<OnceCell<Viewer>>";
     ]);
    ("Socket", [
       "websocket_url: String";
     ]);
    ("ViewerRoom", [
       "id: String";
     ]);
  ]
  let functions_in_order = [
    "deserialize_attachments"; "sanitized_text"; "has_files";
    "has_body"; "automation_ids"; "thread_ids";
    "is_participant_message"; "older"; "identity";
    "matches_local_login"; "token_matches_identity"; "connect";
    "recheck_login"; "check_server_login"; "verify_server_membership";
    "reuse_viewer"; "same_login"; "matches_identity";
    "current_auth"; "check_login"; "auth_headers";
    "authenticated"; "send_authenticated"; "presence";
    "json"; "json_with_timeout"; "accepts_socket";
    "socket_url"; "named_entry"; "resolve_named_dot";
    "primary"; "resolve_room"; "message_page";
    "page"; "reply_page"; "after";
    "react"; "mark_read"; "typing";
    "viewer"; "snapshot"; "send";
  ]
  let match_arms_in_order = [
    "serde_json::Value::String(value)";
    "Attachment::Automation { id, .. }";
    "Attachment::Thread { thread_id }";
    "(None, Some(_))";
    "Some(emoji)";
    "None";
    "\"personal\"";
    "\"workspace\"";
    "Ok(message) if matches_request(&message)";
    "Ok(_)";
    "Err(error)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "The signed-in account changed. Reopen /dot";
    "Dot messaging returned HTTP {0}";
    "Sign in with ChatGPT to open your Dot";
    "Dot conversation requires a local ChatGPT login";
    "Could not check the active account";
    "The active model provider does not expose the app-server's ChatGPT login";
    "Dot conversation requires a matching local ChatGPT login";
    "Timed out verifying your Dot login";
    "User-Agent";
    "Could not reach Dot messaging";
    "This Dot is unavailable.";
    "Accept";
    "Room activity unavailable";
    "Unexpected Dot messaging response";
    "Invalid Dot service URL";
    "The selected Dot changed";
    "This Dot has no messaging room";
    "Invalid Dot room identifier";
    "Invalid messaging endpoint";
    "Could not verify the signed-in Dot viewer";
    "Could not verify the selected Dot account";
    "The selected Dot room changed";
    "The viewer is missing from the room";
    "The room belongs to another viewer";
    "The Dot is missing from the selected room";
    "Dot history repeated an older page cursor";
    "Could not verify the send acknowledgement";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/select_mode.rs (841 upstream lines) ---- *)
(* Keyboard-owned transcript cursor and mark state over the existing  *)
(* selection snapshot.  An empty `Selection` is the caret. Marking on *)
(* ly records its fixed and active anchors here; copying, retained re *)
(* visions, serialization, and asynchronous completion remain owned b *)
(* y `Selection`. A numeric prefix appl *)
module Transcript_view_select_mode = struct
  let upstream_lines = 841
  let constants : (string * string) list = []
  let enums = [
    ("PendingYank", [
       "Motion"; "Beginning";
     ]);
    ("Scope", [
       "Text"; "Table"; "Block";
     ]);
    ("CursorMotion", [
       "Character"; "Rows"; "WordForward"; "WordBackward";
       "WordEnd"; "LineStart"; "LineEnd"; "Beginning";
       "End";
     ]);
  ]
  let structs = [
    ("SelectMode", [
       "count: VimCounts"; "mark: Option<Mark>"; "yank: Option<PendingYank>"; "preferred_column: Option<u16>";
       "table_caret: Option<table::CellPosition>"; "search_origin: Option<SelectSearchOrigin>";
     ]);
    ("Mark", [
       "anchor: Anchor"; "active: Anchor"; "anchor_edges: Option<(Anchor, Anchor)>"; "active_edges: Option<(Anchor, Anchor)>";
       "unit: SelectionUnit"; "scope: Scope";
     ]);
    ("SelectSearchOrigin", [
       "mark: Option<Mark>"; "preferred_column: Option<u16>"; "table_caret: Option<table::CellPosition>"; "start: Anchor";
       "end: Anchor";
     ]);
  ]
  let functions_in_order = [
    "at"; "table"; "pager_motion";
    "cancel_pending"; "clear_mark"; "cursor";
    "cursor_position"; "padding_column"; "begin_select_mode";
    "is_select_mode"; "cancel_vim_count"; "is_yanking_history";
    "finish_jump_to_beginning"; "end_select_mode"; "handle_select_mode_key";
    "finish_select_copy"; "exit_select_mode"; "start_select_mark";
    "clear_select_mark"; "swap_select_ends"; "reveal_select_cursor";
    "render_select_cursor"; "select_cursor_link_in"; "select_cursor_link";
    "adopt_select_mouse_range"; "move_select_cursor_to_search_match";
  ]
  let match_arms_in_order = [
    "Scope::Table(table)";
    "Scope::Text | Scope::Block(_)";
    "(KeyCode::Char('h'), KeyModifiers::NONE)";
    "(KeyCode::Char('l'), KeyModifiers::NONE)";
    "(KeyCode::Char('k'), KeyModifiers::NONE)";
    "(KeyCode::Char('j'), KeyModifiers::NONE)";
    "(KeyCode::Char('w'), KeyModifiers::NONE)";
    "(KeyCode::Char('b'), KeyModifiers::NONE)";
    "(KeyCode::Char('e'), KeyModifiers::NONE)";
    "(KeyCode::Home | KeyCode::Char('0'), KeyModifiers::NONE)";
    "| (KeyCode::Char('f'), KeyModifiers::CONTROL)";
    "(KeyCode::Char('u'), KeyModifiers::CONTROL)";
    "(KeyCode::Char('d'), KeyModifiers::CONTROL)";
    "(KeyCode::Char('g'), KeyModifiers::SHIFT)";
    "(KeyCode::End, KeyModifiers::CONTROL)";
    "Scope::Text";
    "Scope::Block(block)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Char"; "Esc"; "Enter"; "Left";
    "Right"; "Up"; "Down"; "Home";
    "End"; "PageUp"; "PageDown";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/input.rs (712 upstream lines) ---- *)
(* Transcript gestures leave ordinary typing and composer editing wit *)
(* h the existing input path. Stationary link clicks open on release; *)
(*  dragging or scrolling keeps the gesture in selection. Shift-click *)
(*  extends the existing selection from its original text unit. Optio *)
(* nal automatic copying happens only w *)
module Transcript_view_input = struct
  let upstream_lines = 712
  let constants : (string * string) list = []
  let enums = [
    ("ViewAction", [
       "Changed"; "ExitSelectMode"; "Copy"; "CopyOnSelect";
       "PrimarySelection"; "CopyAndFollow"; "OpenAgent"; "OpenLink";
       "Dot"; "OpenDocument";
     ]);
    ("MouseMode", [
       "Interactive"; "Selection";
     ]);
    ("JumpTarget", [
       "Beginning"; "Latest";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "from"; "hint_label"; "from_key";
    "selection_copy"; "link_at"; "reader_link_at";
    "reader_destination"; "cycle_document_link"; "document_link";
    "paint_document_link"; "navigate_pager"; "owns_interaction_key";
    "handle_key"; "press_uses_painted_rows"; "handle_mouse";
    "handle_selection_mouse"; "handle_mouse_with_mode"; "handle_selection_key";
    "handle_scroll_key"; "pointer_down";
  ]
  let match_arms_in_order = [
    "ReaderLink::Agent(id)";
    "ReaderLink::External(url)";
    "ReaderLink::Document(link)";
    "Self::Beginning";
    "Self::Latest";
    "(KeyCode::Home, KeyModifiers::CONTROL)";
    "(KeyCode::End, KeyModifiers::CONTROL)";
    "ViewAction::CopyOnSelect(_)";
    "ViewAction::PrimarySelection(_)";
    "ViewAction::Dot(_)";
    "| ViewAction::OpenLink(_)";
    "Some(index) if forward";
    "Some(index)";
    "None if forward";
    "None";
    "MouseEventKind::ScrollUp | MouseEventKind::ScrollDown";
    "MouseEventKind::Down(MouseButton::Right) if inside";
    "MouseEventKind::Down(MouseButton::Left)";
    "MouseEventKind::Drag(MouseButton::Left) if dragging";
    "MouseEventKind::Up(MouseButton::Left) if dragging";
    "(KeyCode::PageUp | KeyCode::PageDown, KeyModifiers::NONE)";
    "(KeyCode::Esc, KeyModifiers::NONE) if self.can_return_to_latest()";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Home"; "Char"; "End"; "Esc";
    "Enter"; "Left"; "Right"; "Up";
    "Down"; "PageUp"; "PageDown";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- ui_tree/render/text.rs (708 upstream lines) ---- *)
(* Prepared inline text retains styled chunks and their legal line br *)
(* eaks across leaves. *)
module Ui_tree_render_text = struct
  let upstream_lines = 708
  let constants = [
    ("TAB_SPACES", "\" \"");
  ]
  let enums = [
    ("RunText", [
       "Icon"; "Slice"; "Space";
     ]);
    ("BreakBefore", [
       "Preferred"; "AfterHyphenBeforeDigit"; "Emergency";
     ]);
    ("Cut", [
       "Viewport"; "LineClamp";
     ]);
  ]
  let structs = [
    ("Paint", [
       "modifiers: Style"; "foreground: Option<Color>"; "background: Option<Color>"; "href: Option<Arc<String>>";
       "badge: Option<BadgeColor>"; "inline_code: bool"; "preserve_whitespace: bool"; "break_long_words: bool";
     ]);
    ("Run", [
       "break_before: bool"; "text: RunText"; "paint: Paint";
     ]);
    ("Chunk", [
       "runs: Vec<Run>"; "width_cells: usize"; "trailing_space: Option<Paint>"; "break_before: BreakBefore";
     ]);
    ("PreparedText", [
       "has_authored_break: bool"; "lines: Vec<Vec<Chunk>>";
     ]);
    ("InlineText", [
       "after_span: bool"; "text: PreparedText"; "completed: Vec<Chunk>"; "line: Vec<Run>";
       "space: Option<Paint>";
     ]);
  ]
  let functions_in_order = [
    "style"; "new"; "slice";
    "deref"; "eq"; "glyph";
    "end_span"; "push_flex_leaf"; "push_leaf";
    "push_icon"; "push_badge"; "push_box";
    "finish_line"; "push_sanitized"; "finish";
    "join_graphemes"; "break_offsets"; "ascii_word_break";
    "chunks"; "is_badge"; "prefers_break_before";
    "tab_paint"; "minimum_cells"; "width_at";
    "push"; "layout"; "fit_visual_line";
    "visit_chunks";
  ]
  let match_arms_in_order = [
    "Self::Slice(text, bytes)";
    "Self::Icon(text)";
    "Self::Space";
    "Self::Check";
    "Self::X";
    "Self::Error";
    "Self::Warning";
    "Self::Info";
    "Self::Clock";
    "Self::Circle";
    "Self::EmptyCircle";
    "Self::CircleDashed";
    "Self::ArrowUp";
    "Self::ArrowDown";
    "Self::ArrowLeft";
    "Self::ArrowRight";
    "Self::Timer";
    "Self::Branch";
    "Self::Code";
    "BadgeChildren::Label(_)";
    "BadgeChildren::Icon([icon])";
    "BadgeChildren::Leading(icon, _)";
    "BadgeChildren::Trailing(_, icon)";
    "'-' if next.is_ascii_digit()";
    "'-'";
    "&& first.is_ascii_graphic()";
    "Some('-')";
    "BreakBefore::Preferred";
    "BreakBefore::AfterHyphenBeforeDigit";
    "BreakBefore::Emergency";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/dot_navigation.rs (683 upstream lines) ---- *)
(* Message focus uses stable room identities, while the shared select *)
(* ion owns the frozen caret. *)
module Transcript_view_dot_navigation = struct
  let upstream_lines = 683
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("Focus", [
       "id: String"; "request: Option<String>"; "index: usize"; "can_reply: bool";
       "notice: Option<&'static str>";
     ]);
  ]
  let functions_in_order = [
    "message_cell"; "focus_row"; "at";
    "index_in"; "matches"; "dot_content_height";
    "render_dot_background"; "pending_dot_anchor"; "reanchor_dot_file";
    "visible_dot_files"; "dot_notice"; "has_dot_focus";
    "end_dot_navigation"; "focus_dot_entry"; "focus_dot_message_at";
    "begin_dot_navigation"; "focus_dot_search_result"; "dot_key";
    "focus_first_dot_message"; "dot_footer"; "paint_dot_focus";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let wording = [
    "This message has no text to copy";
    "This message is unavailable for reactions.";
    "a or : react · + latest · s select · c copy · / find · g/G ends · PgUp/PgDn page · Ctrl+u/d half page";
    "a or : react · + latest · j/k move · PgUp/PgDn page · Ctrl+u/d half page · g/G ends · / find · Enter replies";
    "No replies to this message";
    "This message has no text to select";
    "· r reply";
    "Replies · Esc to navigate";
    "Replies · Failed to load · PgUp retry · Esc back";
    "Replies · Loading… · Esc back";
    "Replies · Esc back";
    "Select text · Enter open link · v mark · arrows move · c copy{reply} · Esc back";
    "Enter open link · c copy{reply} · v mark · Esc back";
    "Select text · v mark · arrows move · c copy{reply} · Esc back";
    "Replies{reply} · : react · Tab · Esc · ?";
    "Replies · Tab edit · Esc back{reply} · : react · ? help";
    "Messages · ↑/↓{reply} · : react · s select · c copy · ?";
    "Messages · ↑/↓ move{reply} · : react · s select · c copy · Enter replies · ? help · Esc edit";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/layout.rs (661 upstream lines) ---- *)
(* Width-specific layouts for the visible transcript and nearby histo *)
(* ry.  Mutable cells refresh each frame, then share that frame's lay *)
(* out across measurement and paint. Stable cells also invalidate whe *)
(* n animation ticks, syntax themes, or terminal colors change. *)
module Transcript_view_layout = struct
  let upstream_lines = 661
  let constants = [
    ("MIN_ENTRY_LIMIT", "64");
    ("MAX_ENTRY_LIMIT", "512");
    ("MAX_CACHED_LAYOUT_BYTES", "8 * 1024 * 1024");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("ActivityTranscriptLines", [
       "activity: Vec<HyperlinkLine>"; "auxiliary: Vec<HyperlinkLine>"; "disclosure: Option<ActivityDisclosure>";
     ]);
    ("LayoutCache", [
       "images: image_requests::TranscriptImages"; "entries: Vec<CachedLayout>"; "viewport_height: u16"; "document_resize_preview: bool";
       "frame: u64"; "render_state: Option<RenderState>"; "dot_test_size: Option<Option<(u32, u32)>>";
     ]);
    ("RenderState", [
       "theme: u64"; "document_links: crate::markdown_render::preferences::DocumentLinks"; "foreground: Option<(u8, u8, u8)>"; "background: Option<(u8, u8, u8)>";
       "color_level: crate::terminal_palette::StdoutColorLevel"; "cell_size: Option<(u32, u32)>";
     ]);
    ("CachedLayout", [
       "source: Weak<dyn HistoryCell>"; "width: u16"; "presentation: CellPresentation"; "layout: Arc<TextLayout>";
       "rendered_frame: u64"; "animation_tick: Option<u64>";
     ]);
    ("CellPresentation", [
       "summarized: bool"; "separated: bool"; "shares_prompt_background: bool"; "turn_tip_space: bool";
       "expanded: bool"; "bidi_layout: bool"; "disclosure: bool"; "detailed: bool";
       "image_protocol: Option<crate::pets::ImageProtocol>";
     ]);
  ]
  let functions_in_order = [
    "from_cell"; "activity_layout"; "cell_content_layout";
    "is_rich_user_prompt"; "rich_image_protocol"; "content_presentation";
    "layout"; "refit_tool_image"; "base_layout";
    "stale_dot_size"; "current_layout"; "entry_layout";
    "cell_size"; "set_document_resize_preview"; "has_mutable_source";
    "begin_frame"; "get"; "has_visible_content";
    "clear_summaries"; "clear"; "trim_to_viewport";
    "evict";
  ]
  let match_arms_in_order = [
    "(true, Some(ActivityDisclosure::OutputLines(_)))";
    "(true, Some(ActivityDisclosure::Generic) | None)";
    "(false, Some(ActivityDisclosure::OutputLines(count)))";
    "(false, Some(ActivityDisclosure::Generic) | None)";
    "Some(offset)";
    "None";
    "(Some(previous), Some(current))";
    "(None, None)";
    "turn_details::TurnRow::Prompt { label, .. }";
    "turn_details::TurnRow::Tools(_) | turn_details::TurnRow::Member { .. }";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "− Show less";
    "− Hide details";
    "+ Show details";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- config_panel/render.rs (606 upstream lines) ---- *)
(* Render the configuration catalog and its child choice picker. *)
module Config_panel_render = struct
  let upstream_lines = 606
  let constants = [
    ("EFFECTS_VIEW_ID", "\"config-effects\"");
  ]
  let enums = [
    ("SettingItemContext", [
       "Group"; "Search";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "reasoning_summary"; "effects"; "effects_with_toggle_states";
    "mouse_scroll_speed"; "notification_condition"; "copy_on_select";
    "right_click_paste"; "session_picker_layout"; "resume_directory";
    "render"; "desired_height"; "header";
    "hint"; "setting_item"; "picker";
    "cursor_pos";
  ]
  let match_arms_in_order = [
    "Ok(index)";
    "Err(index)";
    "ConfigSettingValue::Unavailable { reason }";
    "ConfigSettingValue::Editor { .. }";
    "ConfigSettingValue::NotificationTest";
    "SettingItemContext::Group";
    "SettingItemContext::Search";
  ]
  let app_events_in_order = [
    "SaveReasoningSummary"; "SaveConfigPreference";
  ]
  let key_codes_in_order = [
    "Char";
  ]
  let wording = [
    "Reasoning summary";
    "Choose the reasoning summary style for new chats";
    "Animations";
    "Animate the welcome screen, working indicator, and transitions";
    "Composer stars";
    "Show stars briefly for new Astra tasks";
    "Effects";
    "Configure visual effects";
    "Turn on Animations to show Astra task stars";
    "Mouse scroll speed";
    "Choose a mouse-wheel speed for the fullscreen transcript";
    "1× (default)";
    "Unfocused";
    "Always";
    "Notify when";
    "Notify only while you are away or while this terminal is focused too";
    "Auto (default)";
    "Off";
    "Copy on select";
    "Copy transcript, footer, and composer selections on release; Auto follows terminal defaults";
    "Right-click paste";
    "Dense";
    "Comfortable";
    "Session picker layout";
    "Choose tighter rows or a roomier list when resuming and forking conversations";
    "Ask";
    "Current directory";
    "Session directory";
    "Resume directory";
    "Choose the working directory when resuming, with --cd taking precedence for this session";
    "Requires --cd for remote sessions";
    "Changes save automatically";
    "Configuration";
    "clear search/close";
    "clear search";
    "Type to search settings";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- terminal_capabilities/keyboard_modes.rs (604 upstream lines) ---- *)
(* Terminal keyboard enhancement setup and teardown helpers.  The TUI *)
(*  pairs pushes and pops on each screen's keyboard enhancement stack *)
(* , but process exit gets a stronger reset so the parent shell does  *)
(* not inherit enhanced key reporting if a terminal misses the normal *)
(*  stack pop. Windows terminal detecti *)
module Terminal_capabilities_keyboard_modes = struct
  let upstream_lines = 604
  let constants = [
    ("DISABLE_KEYBOARD_ENHANCEMENT_ENV_VAR", "\"CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT\"");
    ("REPORTS_KEY_RELEASES", "AtomicBool::new( false)");
    ("WINDOWS_VSCODE_DETECTION", "std::sync::OnceLock::new()");
  ]
  let enums = [
    ("VscodeDetection", [
       "VsCode"; "Other"; "Unknown";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_modifier_key_reporting"; "keyboard_enhancement_disabled"; "detect_keyboard_enhancement_supported";
    "keyboard_enhancement_disabled_for"; "parse_bool_env"; "activation_release_may_be_paired";
    "running_in_vscode_terminal"; "detect_vscode_terminal"; "windows_vscode_detection";
    "read_windows_vscode_detection"; "read_windows_vscode_detection_with_timeout"; "enable_keyboard_enhancement";
    "keyboard_enhancement_flags"; "supports_modifier_key_reporting"; "reports_key_releases";
    "set_reports_key_releases"; "running_in_tmux_session"; "tmux_session_detected";
    "tmux_should_enable_modify_other_keys_for"; "restore_keyboard_enhancement_stack"; "reset_keyboard_reporting_after_exit";
    "write_ansi"; "execute_winapi"; "is_ansi_code_supported";
  ]
  let match_arms_in_order = [
    "Some(\"1\")";
    "Some(value) if value.eq_ignore_ascii_case(\"true\")";
    "Some(value) if value.eq_ignore_ascii_case(\"yes\")";
    "Some(\"0\")";
    "Some(value) if value.eq_ignore_ascii_case(\"false\")";
    "Some(value) if value.eq_ignore_ascii_case(\"no\")";
    "Ok(Some(_))";
    "Ok(None)";
    "Err(_)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT";
    "\\x1b[=8;2u";
    "\\x1b[=8;3u";
    "set TERM_PROGRAM";
    "TERM_PROGRAM=";
    "TMUX";
    "TMUX_PANE";
    "\\x1b[<u";
    "keyboard enhancement reset is not implemented for the legacy Windows API";
    "\\x1b[>4;2m";
    "modifyOtherKeys enable is not implemented for the legacy Windows API";
    "\\x1b[>4;0m";
    "modifyOtherKeys reset is not implemented for the legacy Windows API";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/disclosure.rs (594 upstream lines) ---- *)
(* Local activity disclosure keyed by retained tool identities, indep *)
(* endent of text selection. Controls appear only while activity is f *)
(* ocused; copied text and full-transcript search remain source based *)
(* . *)
module Transcript_view_disclosure = struct
  let upstream_lines = 594
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("Disclosure", [
       "expanded: HashSet<String>"; "focused: Option<(EntryKey, Vec<String>)>"; "resume_after_approval: Option<(ThreadId, String)>"; "anchor_control: Option<(EntryKey, usize)>";
       "live_ids: Vec<String>"; "keymap: RuntimeKeymap";
     ]);
  ]
  let functions_in_order = [
    "default"; "focus"; "is_expanded";
    "sync_patch_approval"; "is_activity_focused"; "clear_activity_focus";
    "sync_live_activity"; "activity_ids"; "displayed_activity_ids";
    "render_disclosure"; "disclosure_hover_area"; "disclosure_at";
    "toggle_disclosure_at"; "handle_disclosure_key"; "canonical_activity_index";
    "focus_activity"; "toggle_activity"; "disclosure_footer";
  ]
  let match_arms_in_order = [
    "ListAction::Cancel";
    "ListAction::Accept";
    "ListAction::MoveLeft | ListAction::MoveRight";
    "| ListAction::JumpBottom";
    "ListAction::MoveUp";
    "ListAction::PageUp";
    "ListAction::JumpTop";
    "ListAction::MoveDown";
    "ListAction::PageDown";
    "ListAction::JumpBottom";
    "| ListAction::Cancel";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- pets/ambient.rs (591 upstream lines) ---- *)
(* Ambient terminal rendering for the Codex companion.  Ambient pets  *)
(* reuse the same extracted image frames as the full-screen viewer bu *)
(* t are rendered through a different ownership split: ratatui still  *)
(* owns the transcript/composer layout, while the sprite itself is em *)
(* itted through the terminal image pro *)
module Pets_ambient = struct
  let upstream_lines = 591
  let constants = [
    ("PET_TARGET_HEIGHT_PX", "75");
    ("PET_COMPOSER_GAP_PX", "10");
    ("TERMINAL_ROW_HEIGHT_PX", "15");
    ("FAILED_LIFETIME", "Duration::from_secs(60 * 60)");
    ("WAITING_LIFETIME", "Duration::from_secs(24 * 60 * 60)");
    ("REVIEW_LIFETIME", "Duration::from_secs(7 * 24 * 60 * 60)");
  ]
  let enums = [
    ("PetNotificationKind", [
       "Running"; "Waiting"; "Review"; "Failed";
     ]);
  ]
  let structs = [
    ("PetNotification", [
       "kind: PetNotificationKind"; "body: String"; "updated_at: Instant";
     ]);
    ("AmbientPetDraw", [
       "frame: PathBuf"; "protocol: ImageProtocol"; "x: u16"; "y: u16";
       "clear_top_y: u16"; "columns: u16"; "rows: u16"; "height_px: u16";
       "sixel_dir: PathBuf";
     ]);
    ("AmbientPet", [
       "pet: Pet"; "support: PetImageSupport"; "frames: Vec<PathBuf>"; "sixel_dir: PathBuf";
       "frame_requester: FrameRequester"; "notification: Option<PetNotification>"; "animation_started_at: Instant"; "animations_enabled: bool";
     ]);
    ("ImageSize", [
       "columns: u16"; "rows: u16"; "height_px: u16";
     ]);
    ("AnimationFrameTick", [
       "sprite_index: usize"; "delay: Option<Duration>";
     ]);
  ]
  let functions_in_order = [
    "animation_name"; "label"; "fallback_body";
    "lifetime"; "new"; "is_expired";
    "area"; "load"; "set_notification";
    "sync_notification"; "set_animations_enabled"; "image_enabled";
    "image_protocol"; "image_columns"; "set_image_support_for_tests";
    "schedule_next_frame"; "next_frame_delay"; "draw_request";
    "preview_draw_request"; "visible_notification"; "current_animation";
    "current_frame_path"; "first_idle_frame_path"; "frame_path_for_sprite_index";
    "image_size"; "composer_gap_rows"; "default_image_support";
    "current_animation_frame"; "frame_at_elapsed"; "nanos_to_duration";
    "notification_height"; "test_ambient_pet"; "test_animation";
  ]
  let match_arms_in_order = [
    "Self::Running";
    "Self::Waiting";
    "Self::Review";
    "Self::Failed";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Running";
    "Needs input";
    "Ready";
    "Blocked";
    "Thinking";
    "load ambient pet";
    "Test";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- recap/player.rs (586 upstream lines) ---- *)
(* Play the title while gathering stats, then reuse the prepared high *)
(* lights on replay. *)
module Recap_player = struct
  let upstream_lines = 586
  let constants = [
    ("TITLE_SECONDS", "4.");
    ("FADE_SECONDS", "0.72");
    ("BUSY_SECONDS", "10.");
    ("NO_HISTORY", "\"Your recap needs 5 prompts in 3 conversations on 2 days on this device.\"");
    ("ACCOUNT", "\"Sign in to the same ChatGPT account to watch your recap.\"");
    ("SETTLE_SECONDS", "6.");
    ("LATER", "\"Replay later with \"");
    ("COMMAND", "\"/usage\"");
    ("UNMUTE", "\"Esc to cancel · M to unmute\"");
  ]
  let enums = [
    ("Outcome", [
       "Finished"; "Cancelled"; "Unavailable";
     ]);
    ("Loading", [
       "Finding"; "Reading"; "Music";
     ]);
    ("Control", [
       "Play"; "Exit"; "Mute"; "Resize";
       "Resume"; "Idle";
     ]);
    ("Hint", [
       "Replay"; "Mute"; "Unmute"; "Cancel";
     ]);
    ("Frame", [
       "Opening"; "Card";
     ]);
  ]
  let structs = [
    ("Terminal", [
       "tui: &'a mut Tui"; "display: FullscreenGraphics"; "blossom: display::Blossom"; "opening: Vec<u8>";
       "last_grid: Option<(u16, u16, display::Viewport)>"; "output: io::Stdout";
     ]);
  ]
  let functions_in_order = [
    "draw"; "run"; "input";
    "playback"; "fade"; "caption";
    "enter"; "drop";
  ]
  let match_arms_in_order = [
    "Self::Finding | Self::Reading { .. }";
    "Self::Music";
    "Ok(samples)";
    "Err(_)";
    "Ok(result)";
    "Err(message)";
    "Control::Exit";
    "Control::Mute";
    "Control::Resume";
    "Control::Resize";
    "Control::Idle | Control::Play";
    "Control::Idle | Control::Play | Control::Resize | Control::Resume";
    "Control::Play";
    "Control::Resize | Control::Resume";
    "Control::Idle | Control::Mute";
    "None";
    "KeyCode::Esc";
    "KeyCode::Enter if key.modifiers.is_empty()";
    "KeyCode::Char('c') if key.modifiers.contains(KeyModifiers::CONTROL)";
    "KeyCode::Char('m' | 'M')";
    "Some(TuiEvent::Resume)";
    "Some(TuiEvent::Resize(_))";
    "Some(_)";
    "Some(true)";
    "Some(false)";
    "Self::Replay";
    "Self::Mute";
    "Self::Unmute";
    "Self::Cancel";
    "Frame::Opening(loading)";
    "Frame::Card(film, index) if fits";
    "Frame::Card(..)";
    "Scene::Opening | Scene::Farewell";
    "Scene::Model";
    "Scene::Rays | Scene::Bells | Scene::Colony | Scene::Curl";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Enter"; "Char";
  ]
  let wording = [
    "Your recap needs 5 prompts in 3 conversations on 2 days on this device.";
    "Sign in to the same ChatGPT account to watch your recap.";
    "Codex Recap";
    "Based on sessions saved on this device.";
    "Collecting stats for {}";
    "Preparing music";
    "You’ve been busy! Still counting…";
    "Replay later with";
    "Esc to cancel · M to unmute";
    "Enter replay · Esc exit";
    "Enter to replay · Esc to exit";
    "Esc to cancel · M to mute";
    "Esc to cancel";
    "\\x1b[?2026h\\x1b[?7l\\x1b[48;2;3;10;24m";
    "\\x1b[2J";
    "\\x1b[HEnlarge window";
    "\\x1b[0m\\x1b[?7h\\x1b[?2026l";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- clipboard_copy/worker.rs (583 upstream lines) ---- *)
(* One session-lived worker owns blocking clipboard operations and na *)
(* tive leases. Setup has a five-second budget, but abandoning it can *)
(* not interrupt an OS call. There is no general backlog: the worker  *)
(* stays busy until that call returns. Only the latest selection publ *)
(* ication and one PRIMARY read can wai *)
module Clipboard_copy_worker = struct
  let upstream_lines = 583
  let constants = [
    ("SETUP_TIMEOUT", "Duration::from_secs( 5)");
    ("SETUP_TIMEOUT_MESSAGE", "\"clipboard setup timed out");
  ]
  let enums = [
    ("Setup", [
       "Pending"; "Delivering"; "Abandoned";
     ]);
    ("CopyDestination", [
       "Clipboard"; "Primary"; "ClipboardAndPrimary";
     ]);
    ("PasteSource", [
       "Clipboard"; "Primary";
     ]);
    ("Request", [
       "WarmTextReader"; "Copy"; "Read";
     ]);
    ("Backend", [
       "NotStarted"; "Thread"; "InMemory";
     ]);
  ]
  let structs = [
    ("CopySetup", [
       "phase: Mutex<Setup>"; "frames: FrameRequester"; "owner: Option<Weak<()>>";
     ]);
    ("PendingRead", [
       "frames: FrameRequester"; "deadline: Instant"; "source: PasteSource"; "owner: Weak<()>";
       "response: Option<mpsc::Receiver<Result<String, String>>>"; "expired: bool";
     ]);
    ("Response", [
       "result: CopyResult"; "terminal_sequence: Option<String>";
     ]);
    ("ClipboardWorker", [
       "images: crate::clipboard_paste::image_job::ImageWorker"; "backend: Backend"; "responses: Option<mpsc::Receiver<Response>>"; "pending: Option<(u64, Arc<CopySetup>)>";
       "next_id: u64"; "completed: Option<(u64, CopyResult)>"; "primary: Option<(Arc<str>, Weak<()>)>"; "pending_read: Option<PendingRead>";
       "read_result: Option<(Instant, Weak<()>, Result<String, String>)>";
     ]);
  ]
  let functions_in_order = [
    "timed_out"; "begin_delivery"; "primary_text";
    "send"; "is_busy"; "copy";
    "select"; "copy_to"; "warm_text_reader";
    "ensure_started"; "read_text"; "start_read";
    "text_read_deadline"; "take_text_result"; "advance";
    "start"; "poll"; "drop";
  ]
  let match_arms_in_order = [
    "Self::Clipboard";
    "Self::Primary";
    "Self::ClipboardAndPrimary(plain_text)";
    "Self::NotStarted";
    "Self::Thread(requests)";
    "Self::InMemory(clipboard)";
    "Request::WarmTextReader";
    "PasteSource::Clipboard";
    "PasteSource::Primary";
    "Some(Ok(result))";
    "Some(Err(mpsc::TryRecvError::Disconnected))";
    "None if read.expired";
    "Some(Err(mpsc::TryRecvError::Empty)) | None";
    "Ok(response)";
    "Err(mpsc::TryRecvError::Disconnected)";
    "Err(mpsc::TryRecvError::Empty)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "clipboard setup timed out; copy abandoned";
    "selection ended before clipboard delivery";
    "clipboard worker stopped";
    "nothing to copy: the selected content is empty";
    "no clipboard read pending";
    "clipboard read timed out";
    "could not start clipboard worker: {error}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/turn_details.rs (579 upstream lines) ---- *)
(* Summarize tool invocations on the full-screen conversation surface *)
(* . The transcript, Find, and scrollback retain their original cells *)
(* , including command output. *)
module Transcript_view_turn_details = struct
  let upstream_lines = 579
  let constants : (string * string) list = []
  let enums = [
    ("TurnRow", [
       "Prompt"; "Tools"; "Member"; "Hidden";
     ]);
  ]
  let structs = [
    ("TurnDetails", [
       "preview: bool"; "rows: Vec<Entry>"; "start: usize"; "source: Option<(usize, Option<EntryKey>)>";
       "live: (Vec<String>, Vec<String>, bool)"; "pending: Vec<(usize, Vec<String>)>"; "indexed_snapshot: bool"; "prior_activity_counts: std::collections::HashMap<String, usize>";
     ]);
    ("Entry", [
       "key: EntryKey"; "parent: Option<usize>"; "awaiting_prompt: bool"; "row: Option<TurnRow>";
     ]);
    ("ToolGroup", [
       "anchor: Option<usize>"; "members: Vec<(usize, usize)>"; "command: Option<String>"; "ids: Vec<String>";
       "call_count: usize"; "last_call: Option<String>"; "explored: usize"; "ran: usize";
     ]);
  ]
  let functions_in_order = [
    "ids"; "first_command"; "layout";
    "is_command"; "summary_ids"; "push";
    "finish"; "label"; "child_keys";
    "index_turn"; "sync_cloud_preview"; "sync_live_tool_summary";
    "invalidate_turn_details_from"; "sync_turn_details"; "turn_row";
  ]
  let match_arms_in_order = [
    "Self::Prompt { id, .. }";
    "Self::Tools(group)";
    "Self::Member { command, .. }";
    "Self::Hidden";
    "(0, _)";
    "(_, 0)";
    "count";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Search";
    "work:Live";
    "Ran {ran} {noun}";
    "Explored files";
    "Explored files · ran {ran} {noun}";
    "{count} tool calls · {label}";
    "1 previous message";
    "{count} previous messages";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- pets/mod.rs (575 upstream lines) ---- *)
(* Ambient terminal pets configured from the /pets slash command.  Th *)
(* e TUI treats built-in and custom pets differently on purpose: buil *)
(* t-in pets are versioned application assets fetched on demand into  *)
(* a managed CODEX_HOME cache, while custom pets remain entirely user *)
(* -owned data under `$CODEX_HOME/pets/ *)
module Pets_mod = struct
  let upstream_lines = 575
  let constants = [
    ("DEFAULT_PET_ID", "\"codex\"");
    ("DISABLED_PET_ID", "\"disabled\"");
    ("FIRST_PET_SLOT", "253");
    ("AMBIENT_IMAGE_ID", "0xC0DE");
  ]
  let enums = [
    ("PetImageRenderError", [
       "Terminal"; "Asset";
     ]);
  ]
  let structs = [
    ("PetImageRenderState", [
       "last_sixel_clear_area: Option<SixelClearArea>"; "last_kitty_id: Option<u32>"; "spare_kitty_id: Option<u32>";
     ]);
    ("SixelClearArea", [
       "x: u16"; "clear_top_y: u16"; "clear_bottom_y: u16"; "columns: u16";
     ]);
  ]
  let functions_in_order = [
    "ensure_builtin_pack_for_pet"; "load_pet_with_assets"; "fmt";
    "source"; "from"; "render_ambient_pet_image";
    "render_pet_picker_preview_image"; "has_sixel_area"; "forget_sixel_area";
    "render_pet_image"; "is_kitty_protocol"; "clear_sixel_area";
  ]
  let match_arms_in_order = [
    "Self::Terminal(err)";
    "Self::Asset(err)";
    "ImageProtocol::Kitty";
    "ImageProtocol::KittyLocalFile";
    "ImageProtocol::Sixel";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "join pet load task";
    "terminal image write failed: {err}";
    "pet image asset unavailable: {err}";
    "read {}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- config_panel/mod.rs (544 upstream lines) ---- *)
(* Catalog of TUI configuration editors and directly editable prefere *)
(* nces shown by `/config`.  This module defines the stable grouping, *)
(*  copy, search terms, and displayed values. Rendering and interacti *)
(* on live in later modules so they can consume one ordered catalog. *)
module Config_panel_mod = struct
  let upstream_lines = 544
  let constants : (string * string) list = []
  let enums = [
    ("ConfigEditor", [
       "Theme"; "Effects"; "StatusLine"; "TerminalTitle";
       "Keyboard"; "ModelProviders"; "ReasoningSummary"; "MouseScrollSpeed";
       "SessionPickerLayout"; "ResumeDirectory"; "CopyOnSelect"; "RightClickPaste";
       "NotificationCondition";
     ]);
    ("ResumeCurrentAvailability", [
       "Available"; "RequiresCwdOverride";
     ]);
    ("ConfigSection", [
       "Appearance"; "Notifications"; "Input"; "Sessions";
       "TextSelection";
     ]);
    ("ConfigSettingValue", [
       "Toggle"; "Editor"; "DependentToggle"; "NotificationTest";
       "Unavailable";
     ]);
  ]
  let structs = [
    ("ConfigPanelUpdate", [
       "tui: Tui"; "keymap: ListKeymap"; "status: ConfigPanelStatus"; "notice: Option<String>";
     ]);
    ("PickerState", [
       "tab: Option<String>"; "selected: Option<usize>"; "query: Option<String>"; "notice: Option<String>";
     ]);
    ("ConfigPanelStatus", [
       "transcript_mode: crate::transcript_mode::TranscriptMode"; "workspace_enabled: bool"; "copy_on_select: bool"; "right_click_paste: Result<bool, &'static str>";
       "custom_notification_filters: bool"; "reasoning_summary: Result<Option<ReasoningSummary>, &'static str>";
     ]);
    ("ConfigEditorHandoff", [
       "editor: ConfigEditor"; "activation_key: KeyBinding"; "activation: Arc<Mutex<ConfigEditorActivation>>";
     ]);
    ("ConfigEditorActivation", [
       "active: bool"; "last_seen_at: Instant";
     ]);
    ("ConfigSetting", [
       "section: ConfigSection"; "label: &'static str"; "description: &'static str"; "keywords: &'static str";
       "value: ConfigSettingValue";
     ]);
    ("ConfigPanel", [
       "settings: Vec<ConfigSetting>"; "picker: ListSelectionView"; "saving: bool"; "editor_opening: Option<ConfigEditorHandoff>";
       "app_event_tx: AppEventSender";
     ]);
  ]
  let functions_in_order = [
    "reasoning_summary_label"; "new"; "mark_activation_seen";
    "mark_activation_seen_at"; "mark_activation_inactive"; "active_at";
    "value"; "title"; "label";
    "settings";
  ]
  let match_arms_in_order = [
    "None";
    "Some(ReasoningSummary::Auto)";
    "Some(ReasoningSummary::Concise)";
    "Some(ReasoningSummary::Detailed)";
    "Some(ReasoningSummary::None)";
    "Self::ModelProviders";
    "Self::ReasoningSummary";
    "Ok(summary)";
    "Err(reason)";
    "Self::Theme";
    "Self::MouseScrollSpeed";
    "Self::SessionPickerLayout";
    "codex_config::types::SessionPickerViewMode::Comfortable";
    "codex_config::types::SessionPickerViewMode::Dense";
    "Self::ResumeDirectory";
    "Some(codex_config::types::ResumeCwdMode::Current)";
    "Some(codex_config::types::ResumeCwdMode::Session)";
    "Self::CopyOnSelect";
    "CopyOnSelect::Auto";
    "CopyOnSelect::Always";
    "CopyOnSelect::Never";
    "Self::RightClickPaste";
    "RightClickPaste::Auto";
    "RightClickPaste::On";
    "RightClickPaste::Off";
    "Ok(_)";
    "Err(_)";
    "Self::NotificationCondition";
    "NotificationCondition::Unfocused";
    "NotificationCondition::Always";
    "Self::Appearance";
    "Self::Notifications";
    "Self::Input";
    "Self::Sessions";
    "Self::TextSelection";
    "Self::Editor { label, .. }";
    "Self::NotificationTest";
    "| Self::Unavailable { .. }";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Paste when nothing is selected, with Auto following platform defaults and On also enabling macOS";
    "Auto (default)";
    "Auto";
    "Concise";
    "Detailed";
    "None";
    "Choose";
    "Automatic";
    "Comfortable";
    "Dense";
    "Ask";
    "Current directory";
    "Session directory";
    "Auto · {}";
    "Off";
    "Unfocused";
    "Always";
    "Configure";
    "Appearance";
    "Notifications";
    "Input";
    "Sessions";
    "Text selection";
    "[x] On";
    "[ ] Off";
    "Send in 5s";
    "Unavailable";
    "Theme";
    "Choose a syntax color palette with a live preview";
    "colors dark light palette";
    "Effects";
    "Configure animations and composer effects";
    "animations motion accessibility spinner starfield stars composer stars";
    "Tips";
    "Show helpful shortcuts and suggestions";
    "welcome hints tooltips";
    "Status line colors";
    "Use theme colors for the model, branch, and other status line details";
    "statusline footer colour";
    "Status line display";
    "Choose and reorder the information below the composer";
    "statusline footer model branch context";
    "Terminal title display";
    "Choose and reorder the information in your terminal tab or window title";
    "title tab window name";
    "Let your terminal notify you when a turn finishes or approval is needed";
    "alerts bell completion approval";
    "Event-specific notifications are configured in config.toml";
    "Notify when";
    "Notify only while you are away or while this terminal is focused too";
    "focus alerts background always unfocused";
    "Turn on notifications to choose when they appear";
    "Test notification";
    "Send in 5 seconds so you can switch apps before the notification appears";
    "alerts bell sound test";
    "Keyboard shortcuts";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- recap/ocean/colony.rs (530 upstream lines) ---- *)
(* Bargmannia profunda and the drawing primitives shared by both siph *)
(* onophores. The translucent bells use subpixel coverage and round t *)
(* ies to even when blending. *)
module Recap_ocean_colony = struct
  let upstream_lines = 530
  let constants = [
    ("ASPECT", "4. / 3.");
    ("INK", "[8, 29, 50]");
    ("SEA", "[65, 158, 161]");
    ("JADE", "[123, 220, 190]");
    ("OPAL", "[192, 251, 224]");
    ("FOAM", "[244, 254, 223]");
    ("COBALT", "[104, 148, 209]");
    ("HONEY", "[255, 185, 101]");
    ("PALE", "[255, 232, 164]");
    ("START", "-8");
    ("END", "124");
    ("PIVOT", "34");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("Glint", [
       "center: Point"; "arc: [Point; 3]"; "alpha: f64";
     ]);
  ]
  let functions_in_order = [
    "span"; "dot"; "polygon";
    "line"; "ellipse"; "glow";
    "jewel"; "shine"; "ease";
    "wave"; "posture"; "bell";
    "trailing"; "paint";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- transcript_view/select_mode/motion.rs (530 upstream lines) ---- *)
(* Cursor motions and marked-range derivation for keyboard transcript *)
(*  selection. *)
module Transcript_view_select_mode_motion = struct
  let upstream_lines = 530
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "move_select_cursor"; "move_select_character"; "move_select_rows";
    "move_select_word"; "logical_line_target"; "move_select_line";
    "select_boundary"; "sync_select_range"; "after_grapheme";
    "before_grapheme"; "selection_endpoint_bounds"; "selection_bounds";
    "anchor_order"; "selectable_graphemes"; "selectable_words";
  ]
  let match_arms_in_order = [
    "CursorMotion::Rows(rows)";
    "other";
    "CursorMotion::Character(code)";
    "CursorMotion::LineStart | CursorMotion::LineEnd";
    "CursorMotion::Beginning | CursorMotion::End";
    "KeyCode::Left";
    "KeyCode::Right";
    "_ if mark.anchor_edges.is_some()";
    "SelectionUnit::Character";
    "SelectionUnit::Word | SelectionUnit::Line";
    "SelectionUnit::Character | SelectionUnit::Word";
    "SelectionUnit::Line";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Left"; "Right"; "Up"; "Down";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- ui_tree/render.rs (523 upstream lines) ---- *)
(* Lay out prepared text, rows, and columns within a terminal viewpor *)
(* t. *)
module Ui_tree_render = struct
  let upstream_lines = 523
  let constants = [
    ("SPACES", "\" \"");
  ]
  let enums = [
    ("Fragment", [
       "Text"; "ListMarker"; "MarkerCell"; "Padding";
       "Gap"; "Background"; "BlankLine"; "Ellipsis";
     ]);
  ]
  let structs = [
    ("Row", [
       "ends_in_marker: bool"; "content_before_edge: bool"; "width: usize"; "edge: Option<(usize, Fragment<'a>)>";
       "last_paint: Option<Cow<'a, Paint>>";
     ]);
  ]
  let functions_in_order = [
    "prepare"; "layout"; "layout_with_pass";
    "width"; "occupies_line"; "has_content";
    "prefix"; "visit"; "place_marker";
    "layout_visible"; "layout_node"; "layout_uncached";
    "sanitize_leaf"; "apply_to";
  ]
  let match_arms_in_order = [
    "| Self::Background(width, _)";
    "Self::ListMarker(..) | Self::BlankLine";
    "Self::MarkerCell(..) | Self::Ellipsis(_)";
    "Self::Text(chunks, _)";
    "Self::Padding(_, paint)";
    "Self::Gap(_, paint)";
    "Self::Background(_, paint)";
    "Self::Ellipsis(paint)";
    "Self::MarkerCell(glyph, paint, surface)";
    "Self::Text(chunks, width)";
    "| Self::Background(width, paint)";
    "| Fragment::MarkerCell(_, _, paint)";
    "NodeKind::Empty | NodeKind::Spacer";
    "NodeKind::Text(text)";
    "Some(true)";
    "Some(false)";
    "None";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- markdown_render/math/render.rs (516 upstream lines) ---- *)
(* Bounded Unicode layout for a deliberately small TeX math subset. A *)
(* ccents apply only to single graphemes so their scope survives term *)
(* inal rendering. Unsupported Unicode scripts use explicit grouping; *)
(*  structured layouts remain bounded. *)
module Markdown_render_math_render = struct
  let upstream_lines = 516
  let constants = [
    ("MAX_ROWS", "16");
    ("MAX_COLUMNS", "256");
  ]
  let enums = [
    ("MathMode", [
       "Inline"; "Display"; "NestedDisplay";
     ]);
    ("SequenceEnd", [
       "Input"; "Group"; "Cell";
     ]);
  ]
  let structs = [
    ("Layout", [
       "rows: Vec<String>"; "baseline: usize";
     ]);
    ("RenderedMath", [
       "text: String"; "required_width: Option<usize>";
     ]);
    ("MathParser", [
       "remaining: &'a str"; "depth: usize"; "mode: MathMode"; "stack_annotations: bool";
       "has_matrix: bool";
     ]);
  ]
  let functions_in_order = [
    "text"; "width"; "join";
    "single"; "render"; "take";
    "sequence"; "argument"; "atom";
    "atom_inner"; "command"; "symbol";
    "delimiter";
  ]
  let match_arms_in_order = [
    "'{'";
    "ch if ch.is_whitespace()";
    "ch if ch.is_control()";
    "'}'";
    "'|'";
    "\"frac\" | \"dfrac\" | \"tfrac\"";
    "\"sqrt\"";
    "\"mathbb\"";
    "\"R\"";
    "\"C\"";
    "\"N\"";
    "\"Z\"";
    "\"Q\"";
    "\"P\"";
    "\"hat\" | \"widehat\"";
    "\"bar\"";
    "\"tilde\" | \"widetilde\"";
    "\"vec\"";
    "\"dot\"";
    "\"ddot\"";
    "\"mathrm\" | \"mathbf\" | \"mathit\"";
    "\"text\" | \"operatorname\"";
    "\"left\" | \"right\" | \"bigl\" | \"bigr\"";
    "'.'";
    "\"quad\" | \"qquad\"";
    "\"sin\" | \"cos\" | \"tan\" | \"log\" | \"ln\" | \"exp\" | \"lim\" | \"max\" | \"min\"";
    "\"alpha\"";
    "\"beta\"";
    "\"gamma\"";
    "\"delta\"";
    "\"epsilon\"";
    "\"varepsilon\"";
    "\"zeta\"";
    "\"eta\"";
    "\"theta\"";
    "\"vartheta\"";
    "\"iota\"";
    "\"kappa\"";
    "\"varkappa\"";
    "\"lambda\"";
    "\"mu\"";
    "\"nu\"";
    "\"xi\"";
    "\"pi\"";
    "\"varpi\"";
    "\"rho\"";
    "\"varrho\"";
    "\"sigma\"";
    "\"varsigma\"";
    "\"tau\"";
    "\"upsilon\"";
    "\"phi\"";
    "\"varphi\"";
    "\"chi\"";
    "\"psi\"";
    "\"omega\"";
    "\"Gamma\"";
    "\"Delta\"";
    "\"Theta\"";
    "\"Lambda\"";
    "\"Xi\"";
    "\"Pi\"";
    "\"Sigma\"";
    "\"Upsilon\"";
    "\"Phi\"";
    "\"Psi\"";
    "\"Omega\"";
    "\"sum\"";
    "\"prod\"";
    "\"coprod\"";
    "\"int\"";
    "\"iint\"";
    "\"iiint\"";
    "\"oint\"";
    "\"infty\"";
    "\"partial\"";
    "\"nabla\"";
    "\"hbar\"";
    "\"ell\"";
    "\"Re\"";
    "\"Im\"";
    "\"aleph\"";
    "\"imath\"";
    "\"jmath\"";
    "\"prime\"";
    "\"angle\"";
    "\"dagger\"";
    "\"ddagger\"";
    "\"pm\"";
    "\"mp\"";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "0123456789+-=()abcdefghijklmnoprstuvwxyz";
    "0123456789+-=()aehijklmnoprstuvx";
    "Gamma";
    "Delta";
    "Theta";
    "Lambda";
    "Sigma";
    "Upsilon";
    "Phi";
    "Psi";
    "Omega";
    "Leftarrow";
    "Rightarrow";
    "Leftrightarrow";
    "Vert";
    "lVert";
    "rVert";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- ui_tree/render/prepare.rs (512 upstream lines) ---- *)
(* Prepare inline content and measure container children before viewp *)
(* ort layout. *)
module Ui_tree_render_prepare = struct
  let upstream_lines = 512
  let constants : (string * string) list = []
  let enums = [
    ("NodeKind", [
       "Text"; "List"; "ListItem"; "Clamped";
       "Col"; "Row"; "Spacer"; "Empty";
     ]);
  ]
  let structs = [
    ("RowPaint", [
       "gap: Paint"; "leading: Paint";
     ]);
    ("PreparedNode", [
       "kind: NodeKind"; "stretches: bool"; "widths: Widths";
     ]);
    ("Widths", [
       "minimum: u64"; "preferred: u64";
     ]);
    ("Flow", [
       "blocks: Vec<PreparedNode>"; "line: Vec<PreparedNode>"; "paint: Paint";
     ]);
  ]
  let functions_in_order = [
    "finish_line"; "take_line"; "sizing";
    "from_node"; "breakable_minimum"; "col";
    "text"; "row"; "flex_items";
    "flex_item"; "list_item"; "collect_items";
    "list"; "collect_inline"; "is_empty";
  ]
  let match_arms_in_order = [
    "NodeKind::Text(text)";
    "NodeKind::Col { children, .. }";
    "NodeKind::ListItem { body, .. }";
    "| NodeKind::Empty";
    "RowWrap::Nowrap";
    "RowWrap::Wrap";
    "UiNode::String(raw)";
    "child";
    "NodeKind::Row { children, .. } | NodeKind::Col { children, .. }";
    "NodeKind::Clamped { content, .. }";
    "ListMarker::None";
    "ListMarker::Bullet";
    "ListMarker::Number";
    "UiNode::Spacer { .. }";
    "UiNode::List { props, children }";
    "UiNode::ListItem { children }";
    "UiNode::Icon(icon)";
    "UiNode::Badge { props, children }";
    "UiNode::Code { children }";
    "UiNode::Box { props, children }";
    "| BoxProps::Directed(DirectedBox::Col(props))";
    "BoxProps::Directed(DirectedBox::Row(props))";
    "UiNode::Col { props, children }";
    "UiNode::Row { props, children }";
    "UiNode::Text { props, children }";
    "UiNode::Link { props, children }";
    "UiNode::Bold { children }";
    "UiNode::Italic { children }";
    "UiNode::Underline { children }";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- keymap_setup/picker.rs (500 upstream lines) ---- *)
(* Shortcut picker construction for `/keymap`.  Keep the shared picke *)
(* r panel and reserved result viewport on the production factory so  *)
(* tabs and search stay anchored in the live picker. *)
module Keymap_setup_picker = struct
  let upstream_lines = 500
  let constants = [
    ("KEYMAP_PICKER_VIEW_ID", "\"keymap-picker\"");
    ("KEYMAP_ALL_TAB_ID", "\"all-shortcuts\"");
    ("KEYMAP_COMMON_TAB_ID", "\"common-shortcuts\"");
    ("KEYMAP_CUSTOM_TAB_ID", "\"custom-shortcuts\"");
    ("KEYMAP_UNBOUND_TAB_ID", "\"unbound-shortcuts\"");
    ("KEYMAP_DEBUG_TAB_ID", "\"debug-shortcuts\"");
    ("KEYMAP_CONTEXT_LABEL_WIDTH", "12");
    ("KEYMAP_ROW_PREFIX_WIDTH", "KEYMAP_CONTEXT_LABEL_WIDTH + 3");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("KeymapActionRow", [
       "context: &'static str"; "context_label: &'static str"; "action: &'static str"; "label: String";
       "description: &'static str"; "binding_summary: String"; "custom_binding: bool";
     ]);
    ("KeymapContextTab", [
       "id: &'static str"; "label: &'static str"; "description: &'static str"; "contexts: &'static [&'static str]";
     ]);
  ]
  let functions_in_order = [
    "is_unbound"; "build_keymap_picker_params"; "build_keymap_picker_params_with_filter";
    "build_keymap_picker_params_for_selected_action"; "build_keymap_picker_params_for_selected_action_with_filter"; "build_keymap_picker_params_for_action";
    "keymap_debug_tab"; "build_keymap_rows"; "keymap_common_rows";
    "keymap_selection_items"; "keymap_selection_item"; "keymap_row_prefix";
    "keymap_header"; "action_count_line"; "keymap_picker_hint_line";
    "keymap_debug_hint_line";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order = [
    "OpenKeymapDebug"; "OpenKeymapActionMenu";
  ]
  let wording = [
    "App";
    "Global and chat-level shortcuts.";
    "Composer";
    "Composer submission and queue shortcuts.";
    "Editor";
    "Inline editor movement and editing shortcuts.";
    "Vim";
    "Vim normal-mode and operator shortcuts.";
    "Navigation";
    "Pager and selection-list navigation shortcuts.";
    "Agents";
    "Shared agents dashboard shortcuts.";
    "Approval";
    "Approval prompt shortcuts.";
    "All";
    "All configurable shortcuts.";
    "No shortcuts available";
    "No configurable shortcuts are available";
    "Common";
    "Frequently customized shortcuts.";
    "No common shortcuts";
    "No common shortcut actions are available";
    "Customized ({custom_count})";
    "Root-level shortcut overrides.";
    "No customized shortcuts";
    "No root-level keymap overrides have been configured";
    "Unbound ({unbound_count})";
    "Actions without an active shortcut.";
    "No unbound shortcuts";
    "Every configurable action currently has a shortcut";
    "No shortcuts in this group";
    "No configurable actions are available in this group";
    "Type to search shortcuts";
    "Debug";
    "Inspect keypresses from your terminal.";
    "See the key Codex detects and any shortcuts assigned to it.";
    "Inspect keypresses";
    "Press Enter, then any key to inspect it (Ctrl+C exits)";
    "Open a live inspector that shows the detected key, config key, and matching actions";
    "debug inspect keypress key terminal detected actions";
    "Custom";
    "Default";
    "Keymap";
    "1 action.";
    "group ·";
    "edit shortcut ·";
    "custom ·";
    "unbound ·";
    "start inspector ·";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- dot/irc.rs (494 upstream lines) ---- *)
(* Render Dot messages with a responsive clock and speaker gutter. *)
module Dot_irc = struct
  let upstream_lines = 494
  let constants : (string * string) list = []
  let enums = [
    ("QuoteStyle", [
       "Plain"; "Link"; "Gutter";
     ]);
    ("ReplyLabel", [
       "Inline"; "Unknown"; "Count";
     ]);
    ("ReactionStatus", [
       "Pending"; "Unconfirmed"; "Failed";
     ]);
    ("Part", [
       "Text"; "Session"; "Automation"; "File";
     ]);
  ]
  let structs = [
    ("Gutter", [
       "clock_width: usize"; "nick_width: usize"; "rail_width: usize";
     ]);
    ("ReactionSpinner", [
       "started: std::time::Instant"; "motion: crate::motion::MotionMode"; "frames: crate::tui::FrameRequester";
     ]);
    ("DotMessageCell", [
       "quote: Option<QuoteStyle>"; "reaction_status: Option<ReactionStatus>"; "reply_label: Option<ReplyLabel>"; "message: Arc<Message>";
       "viewer: String"; "show_time: bool"; "receipt: Option<String>"; "links: Vec<super::session::Link>";
     ]);
    ("AttachmentRows", [
       "id: Option<String>"; "label: std::ops::Range<usize>"; "end: usize"; "downloadable: bool";
     ]);
    ("MessageFrame", [
       "message_id: String"; "files: Vec<AttachmentRows>"; "protocol: Option<crate::pets::ImageProtocol>"; "cell_size: Option<(u32, u32)>";
       "text_left: usize"; "focus_column: usize"; "focus_rows: std::ops::Range<usize>";
     ]);
  ]
  let functions_in_order = [
    "clock_width"; "new"; "text_left";
    "apply"; "glyph"; "eq";
    "fmt"; "from_cell"; "has_files";
    "sanitized_text"; "transcript_animation_tick"; "raw_lines";
    "display_lines"; "transcript_hyperlink_lines"; "display_hyperlink_lines";
    "markdown"; "is_displayable"; "parts";
    "layout"; "receipt";
  ]
  let match_arms_in_order = [
    "68..";
    "44..";
    "3..";
    "2..";
    "Some(labels)";
    "None";
    "| Attachment::Thread { .. }";
    "Part::Text(text)";
    "Part::Session(id)";
    "Part::Automation(label)";
    "Some(ReactionStatus::Pending(spinner))";
    "Some(ReactionStatus::Failed)";
    "Some(ReactionStatus::Unconfirmed)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "DotMessage";
    "Managed session";
    "Loading";
    "Attachment";
    "Reaction failed";
    "Reaction saved · Dot delivery unconfirmed";
    "%H:%M";
    "Read {}";
    "Read";
    "Delivered";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- keymap_setup/actions.rs (484 upstream lines) ---- *)
(* Catalog and accessors for keymap actions shown by `/keymap`.  The  *)
(* catalog declaration generates both the UI-facing descriptors and t *)
(* he matching root-config accessors. Each entry ties together the co *)
(* nfig path, user-facing context label, stable action name, short de *)
(* scription, and optional feature gate *)
module Keymap_setup_actions = struct
  let upstream_lines = 484
  let constants : (string * string) list = []
  let enums = [
    ("KeymapActionFeature", [
       "FastMode"; "MultiBackend"; "Workspace";
     ]);
    ("KeymapDebugBindingSource", [
       "Custom"; "CustomGlobal"; "Default";
     ]);
  ]
  let structs = [
    ("KeymapActionDescriptor", [
       "context: &'static str"; "context_label: &'static str"; "action: &'static str"; "description: &'static str";
       "required_feature: Option<KeymapActionFeature>";
     ]);
    ("KeymapActionFilter", [
       "fast_mode_enabled: bool"; "multi_backend_enabled: bool"; "workspace_enabled: bool";
     ]);
    ("KeymapDebugActionMatch", [
       "context: &'static str"; "action: &'static str"; "label: String"; "description: &'static str";
       "source: KeymapDebugBindingSource";
     ]);
  ]
  let functions_in_order = [
    "is_visible"; "binding_slot"; "action_label";
    "format_action_binding_summary"; "label"; "matching_actions_for_key_event";
    "debug_binding_source"; "global_fallback_slot";
  ]
  let match_arms_in_order = [
    "None";
    "Some(KeymapActionFeature::FastMode)";
    "Some(KeymapActionFeature::MultiBackend)";
    "Some(KeymapActionFeature::Workspace)";
    "change_host [MultiBackend]";
    "focus_main_composer [Workspace]";
    "focus_sidebar_tabs [Workspace]";
    "focus_sidebar_content [Workspace]";
    "hide_pane [Workspace]";
    "hide_all_sidebars [Workspace]";
    "close_sidebar_tab [Workspace]";
    "sidebar_up [Workspace]";
    "sidebar_down [Workspace]";
    "focus_pane_left [Workspace]";
    "focus_pane_right [Workspace]";
    "minimize_pane_width [Workspace]";
    "maximize_pane_width [Workspace]";
    "equalize_pane_widths [Workspace]";
    "resize_panes [Workspace]";
    "move_divider_left [Workspace]";
    "move_divider_right [Workspace]";
    "toggle_pane_zoom [Workspace]";
    "open_agents";
    "open_transcript";
    "find_transcript";
    "focus_activity";
    "open_external_editor";
    "copy";
    "clear_terminal";
    "toggle_vim_mode";
    "toggle_fast_mode [FastMode]";
    "toggle_raw_output";
    "toggle_side_conversation";
    "leader";
    "interrupt_turn";
    "decrease_reasoning_effort";
    "increase_reasoning_effort";
    "previous_permission_mode";
    "next_permission_mode";
    "edit_queued_message";
    "prompt_stack_back";
    "skip_question";
    "toggle_voice";
    "open_presets";
    "toggle_voice_mute";
    "scroll_up";
    "scroll_down";
    "submit";
    "queue";
    "toggle_shortcuts";
    "history_search_previous";
    "history_search_next";
    "undo";
    "redo";
    "insert_newline";
    "move_left";
    "move_right";
    "move_up";
    "move_down";
    "move_word_left";
    "move_word_right";
    "move_line_start";
    "move_line_end";
    "delete_backward";
    "delete_forward";
    "delete_backward_word";
    "delete_forward_word";
    "kill_line_start";
    "kill_whole_line";
    "kill_line_end";
    "yank";
    "enter_insert";
    "append_after_cursor";
    "append_line_end";
    "insert_line_start";
    "open_line_below";
    "open_line_above";
    "enter_replace_mode";
    "move_word_forward";
    "move_word_backward";
    "move_word_end";
    "find_forward";
    "find_backward";
    "till_forward";
    "till_backward";
    "jump_top";
    "jump_bottom";
    "delete_char";
    "replace_char";
    "toggle_case";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Global";
    "Change where a new conversation runs.";
    "Focus the main conversation composer. A matching Agents binding takes priority in Command Center.";
    "Open the sidebar tab chooser.";
    "Focus the side conversation, or hide it when already focused.";
    "Hide the focused sidebar pane.";
    "Show the main conversation only with a key chord. A matching Agents binding takes priority in Command Center.";
    "Close the active sidebar tab.";
    "Switch to the previous sidebar tab.";
    "Switch to the next sidebar tab.";
    "Focus the parent conversation.";
    "Focus the open side conversation.";
    "Minimize the focused pane width.";
    "Maximize the focused pane width.";
    "Equalize visible pane widths.";
    "Enter keyboard resize mode for visible dividers.";
    "Move the divider left when the side pane has focus.";
    "Move the divider right when the side pane has focus.";
    "Zoom or restore the focused pane.";
    "Open and focus Command Center. A matching Agents binding takes priority there.";
    "Open the transcript overlay.";
    "Find text in the full transcript.";
    "Focus transcript activity groups to expand or collapse their details.";
    "Open the current draft in an external editor.";
    "Copy the last agent response to the clipboard.";
    "Clear the terminal UI.";
    "Turn Vim composer mode on or off.";
    "Turn Fast mode on or off.";
    "Toggle raw scrollback mode.";
    "Switch between a side conversation and its parent.";
    "Set the prefix used by shared leader shortcuts.";
    "Chat";
    "Interrupt the active turn.";
    "Decrease reasoning effort.";
    "Increase reasoning effort.";
    "Switch to the previous available permission mode.";
    "Switch to the next available permission mode.";
    "Move forward through questions, then edit the last queued message.";
    "Move back through questions toward the composer.";
    "Skip the focused question.";
    "Start or stop a voice conversation.";
    "Run or save reusable inputs.";
    "Mute or unmute the voice microphone.";
    "Scroll up by one row.";
    "Scroll down by one row.";
    "Composer";
    "Submit the current composer draft.";
    "Queue the draft while a task is running.";
    "Show or hide the composer shortcut overlay.";
    "Open history search or move to the previous match.";
    "Move to the next history search match.";
    "Undo the last composer edit.";
    "Redo the last composer edit.";
    "Editor";
    "Insert a newline in the editor.";
    "Move the cursor left.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- recap/ocean/colony/curl.rs (478 upstream lines) ---- *)
(* The Vermilion Curl (Marrus claudanielis). The stem and bells move  *)
(* in row-height units, then project onto the same 3:4 pixels as the  *)
(* other colony. *)
module Recap_ocean_colony_curl = struct
  let upstream_lines = 478
  let constants = [
    ("GLINT", "[224, 255, 233]");
    ("RIM", "[139, 244, 217]");
    ("IRIS", "[112, 177, 207]");
    ("GOLD", "[255, 199, 103]");
    ("CREAM", "[255, 235, 158]");
    ("CORAL", "[254, 114, 65]");
    ("BLOOD", "[183, 54, 53]");
    ("ROSE", "[245, 130, 101]");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("Pose", [
       "phase: f64"; "stem: [(Point, f64); 101]";
     ]);
  ]
  let functions_in_order = [
    "pulse"; "drift"; "pitch";
    "at"; "back"; "head";
    "bell"; "tentacles"; "siphosome";
    "paint";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

let covered_files = [
  "src/transcript_view/text.rs";
  "src/ide_context/ipc.rs";
  "src/transcript_view/selection.rs";
  "src/external_agent_config_migration/mod.rs";
  "src/tui/event_stream.rs";
  "src/terminal_capabilities/terminal_probe.rs";
  "src/transcript_view/search.rs";
  "src/pets/model.rs";
  "src/pager_overlay/transcript.rs";
  "src/dot/transport.rs";
  "src/transcript_view/select_mode.rs";
  "src/transcript_view/input.rs";
  "src/ui_tree/render/text.rs";
  "src/transcript_view/dot_navigation.rs";
  "src/transcript_view/layout.rs";
  "src/config_panel/render.rs";
  "src/terminal_capabilities/keyboard_modes.rs";
  "src/transcript_view/disclosure.rs";
  "src/pets/ambient.rs";
  "src/recap/player.rs";
  "src/clipboard_copy/worker.rs";
  "src/transcript_view/turn_details.rs";
  "src/pets/mod.rs";
  "src/config_panel/mod.rs";
  "src/recap/ocean/colony.rs";
  "src/transcript_view/select_mode/motion.rs";
  "src/ui_tree/render.rs";
  "src/markdown_render/math/render.rs";
  "src/ui_tree/render/prepare.rs";
  "src/keymap_setup/picker.rs";
  "src/dot/irc.rs";
  "src/keymap_setup/actions.rs";
  "src/recap/ocean/colony/curl.rs";
]
let covered_count = 33
