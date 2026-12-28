(* ChatWidget long tail (T7 stub-clearing, 2026-12-23 night).
   Upstream: codex-rs/tui/chatwidget/realtime.rs, chatwidget/plugin_catalog.rs
   chatwidget/status_surfaces.rs, chatwidget/user_messages.rs
   chatwidget/input_restore.rs, chatwidget/plugins.rs
   chatwidget/replay.rs, chatwidget/streaming.rs
   chatwidget/interaction.rs, chatwidget/protocol.rs
   chatwidget/settings.rs, chatwidget/rate_limits.rs
   chatwidget/model_popups.rs, chatwidget/input_submission.rs
   chatwidget/rendering.rs, chatwidget/turn_runtime.rs
   chatwidget/quick_dials.rs, chatwidget/usage.rs
   chatwidget/input_flow.rs, chatwidget/session_flow.rs
   chatwidget/reconnect.rs, chatwidget/command_lifecycle.rs
   chatwidget/backend_banners.rs, chatwidget/skills.rs
   chatwidget/permission_popups.rs, chatwidget/connectors.rs
   chatwidget/pets.rs, chatwidget/status_controls.rs
   chatwidget/thread_usage.rs, chatwidget/tool_requests.rs
   chatwidget/constructor.rs at 52baeae.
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

(* ---- chatwidget/realtime.rs (2284 upstream lines) ---- *)
(* TUI orchestration for an app-server-signaled, locally owned WebRTC *)
(*  voice session. Completed captions and both speakers' partials sta *)
(* y bounded across widget replacement. Interleaved speakers retain s *)
(* eparate displays so settled caption text never reanimates. Speech  *)
(* recovery suppresses stale queued ans *)
module Chatwidget_realtime = struct
  let upstream_lines = 2284
  let constants = [
    ("MAX_TRANSCRIPT_BYTES", "1024");
    ("MAX_PENDING_TRANSCRIPT_CELLS", "32");
    ("MAX_REPLAY_TRANSCRIPT_CELLS", "MAX_PENDING_TRANSCRIPT_CELLS + 2");
    ("MAX_PENDING_SPEECH_DELIVERIES", "16");
    ("MAX_RETAINED_DELEGATED_REASONING_TURNS", "16");
    ("MAX_PENDING_SPEECH_ITEM_BYTES", "64 * 1024");
    ("MAX_PENDING_SPEECH_TURN_ID_BYTES", "512");
    ("MAX_SPEAKABLE_FINAL_TOKENS", "990");
    ("AUDIO_METER_SEGMENTS", "5");
    ("AUDIO_METER_NOISE_FLOOR", "512");
    ("AUDIO_METER_FULL_SCALE", "8192");
    ("MAX_REALTIME_AUDIO_METER_FRAMES", "12");
    ("SLEEP_STOP_TIMEOUT", "Duration::from_secs( 35)");
    ("MICROPHONE_METER_INTERVAL", "Duration::from_millis(100)");
    ("SPEAKER_ACTIVITY_HOLD", "Duration::from_millis(500)");
    ("INTERRUPTION_ACKNOWLEDGMENT", "Duration::from_millis(400)");
    ("NEXT_REALTIME_ATTEMPT_ID", "AtomicU64::new(1)");
    ("NEXT_REALTIME_SPEECH_DELIVERY_ID", "AtomicU64::new(1)");
  ]
  let enums = [
    ("PendingSpeechState", [
       "AwaitingTurn"; "Queued"; "Accepted";
     ]);
    ("RealtimeConversationPhase", [
       "Inactive"; "Starting"; "Active"; "Stopping";
     ]);
    ("RealtimeEnd", [
       "Pending"; "Backend"; "SystemSleep";
     ]);
    ("SleepStop", [
       "Waiting"; "Rejected"; "TransportClosed";
     ]);
    ("RealtimeAgentItemOrigin", [
       "Typed"; "Delegated";
     ]);
    ("RealtimeTurnOrigin", [
       "Typed"; "Delegated";
     ]);
    ("StartupRetry", [
       "Available"; "WaitingForStop"; "Used";
     ]);
    ("LiveAttachment", [
       "Pending"; "Rejected";
     ]);
  ]
  let structs = [
    ("PendingRealtimeSpeech", [
       "state: PendingSpeechState"; "captioned: bool"; "input_generation: u64"; "thread_id: ThreadId";
       "turn_id: String"; "item: ThreadItemPayload";
     ]);
    ("RealtimeTranscriptRecord", [
       "role: String"; "text: String"; "complete: bool"; "before_turn_id: Option<String>";
     ]);
    ("RealtimeConversationUiState", [
       "startup_retry: StartupRetry"; "call: Option<VoiceCall>"; "taken_over: bool"; "stop_submitted: bool";
       "session_lock: Option<session_lock::SessionLock>"; "sleep_session: Option<crate::system_sleep::VoiceSession>"; "phase: RealtimeConversationPhase"; "recover_late_transcripts: bool";
       "attempt_id: u64"; "thread_id: Option<ThreadId>"; "handle: Option<RealtimeWebrtcSessionHandle>"; "startup_abort: Option<AbortHandle>";
       "cloud_attachment: Option<AbortHandle>"; "is_cloud_call: bool"; "backend_started: bool"; "live_attachment: Option<LiveAttachment>";
       "webrtc_connected: bool"; "active_since: Option<Instant>"; "finished_duration: Option<Duration>"; "end: RealtimeEnd";
       "failure_recorded: bool"; "sleep_stop: SleepStop"; "microphone_muted: bool"; "microphone_level: usize";
       "speaker_level: usize"; "microphone_intensity: u8"; "speaker_intensity: u8"; "microphone_history: VoiceAmplitudeHistory";
     ]);
  ]
  let functions_in_order = [
    "can_retain_realtime_speech"; "live_transcript_cells"; "realtime_delegation_input";
    "is_private_realtime_agent_item"; "realtime_delegation_display_text"; "realtime_input_fingerprint";
    "realtime_conversation_is_running"; "may_receive_realtime_transcripts"; "has_realtime_handoff";
    "toggle_realtime_conversation"; "start_realtime_conversation"; "realtime_stop_submitted";
    "stop_realtime_conversation"; "on_realtime_webrtc_offer_created"; "is_starting_realtime_attempt";
    "stopping_realtime_attempt"; "begin_call_negotiation"; "begin_cloud_realtime_attachment";
    "finish_cloud_attachment"; "accept_realtime_call"; "on_realtime_conversation_started";
    "on_realtime_webrtc_connected"; "maybe_activate_realtime_conversation"; "is_current_realtime_attempt";
    "note_realtime_typed_input"; "invalidate_realtime_voice_input"; "note_realtime_user_item_started";
    "remember_typed_reasoning_item"; "remember_realtime_delegated_reasoning_turn"; "is_realtime_delegated_reasoning_turn";
    "is_realtime_delegated_reasoning_item"; "should_hide_realtime_delegation"; "is_realtime_delegated_agent_item";
    "complete_realtime_delegated_agent_item"; "speak_completed_realtime_delegation"; "has_pending_realtime_speech";
    "take_undelivered_realtime_speech_for_replay"; "take_realtime_transcript_cells_for_replay"; "realtime_transcript_cells_for_replay";
    "restore_realtime_transcript_cells"; "render_undelivered_realtime_speech"; "accept_realtime_speech";
    "restore_undelivered_realtime_speech"; "restore_realtime_speech"; "restore_all_undelivered_realtime_speech";
    "finish_realtime_turn"; "remove_waiting_realtime_speech"; "forget_realtime_turn_origin";
    "on_realtime_transcript_delta"; "on_realtime_transcript_done"; "finish_realtime_partial_transcripts";
    "realtime_transcript_history_cell"; "flush_realtime_transcript_history"; "take_realtime_transcript_history";
    "realtime_retry_cleanup_pending"; "observe_realtime_terminal"; "on_realtime_error";
    "on_realtime_conversation_closed"; "capture_realtime_session_duration"; "accept_pending_system_sleep";
    "on_realtime_stop_request_error"; "waiting_for_sleep_stop"; "on_realtime_sleep_stop_timeout";
    "on_system_sleep"; "finish_realtime_session_metrics"; "reset_realtime_conversation";
  ]
  let match_arms_in_order = [
    "Ok(offer)";
    "Err(error)";
    "Some((cause, error))";
    "None";
    "Some(bootstrap)";
    "Some((cause, message))";
    "Some(RealtimeTurnOrigin::Typed { input_generation })";
    "Some(RealtimeTurnOrigin::Typed { .. }) | None";
    "Some(index)";
    "None if suppressed_nonfinal";
    "Some(generation)";
    "ServerNotification::ThreadRealtimeError(_)";
    "ServerNotification::ThreadRealtimeClosed(close)";
  ]
  let app_events_in_order = [
    "RealtimeWebrtcOfferCreated"; "RealtimeSleepStopTimeout"; "RealtimeWebrtcConnected";
    "CommitRealtimeTranscriptHistory"; "RealtimeConversationStateChanged";
  ]
  let wording = [
    "<realtime_delegation>";
    "</realtime_delegation>";
    "<input>";
    "</input>";
    "[ANALYSIS]";
    "[COMMENTARY]";
    "&lt;";
    "&gt;";
    "&amp;";
    "Voice conversation is still stopping.";
    "Voice mode is unavailable in side conversations. Return to the main thread first.";
    "Voice requires macOS, an MSVC-based Windows build, or a glibc-based Linux build.";
    "Start a conversation before using voice mode.";
    "Could not locate the local data directory for voice.";
    "Failed to start voice mode: {}";
    "Voice conversation failed: {error}";
    "Failed to restore microphone mute: {error}";
    "Voice connection timed out. Retrying once after cleanup.";
    "Voice conversation failed: {message}";
    "Failed to connect voice mode: {error}";
    "Voice conversation started.";
    "Use /voice mute to mute or /voice to stop.";
    "<source>transcript_tail_flush</source>";
    "[FINAL]";
    "Failed to deliver the voice response.";
    "dropping the oldest deferred voice transcript";
    "Voice connection closed during startup. Retrying once.";
    "Voice conversation ended: {reason}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/plugin_catalog.rs (2079 upstream lines) ---- *)
module Chatwidget_plugin_catalog = struct
  let upstream_lines = 2079
  let constants = [
    ("INSTALLED_PLUGINS_TAB_ID", "\"installed-plugins\"");
    ("MARKETPLACE_TAB_ID_PREFIX", "\"marketplace:\"");
    ("OPENAI_CURATED_TAB_ID", "\"marketplace:openai-curated\"");
    ("PLUGIN_ROW_PREFIX_WIDTH", "6");
    ("LOADING_ANIMATION_DELAY", "Duration::from_secs(1)");
    ("LOADING_ANIMATION_INTERVAL", "Duration::from_millis(100)");
    ("APPS_HELP_ARTICLE_URL", "\"https://help.openai.com/en/articles/11487775-apps-in-chatgpt\"");
    ("PERSONAL_MARKETPLACE_RELATIVE_PATH", "\".agents/plugins/marketplace.json\"");
    ("REMOTE_LOADING_TAB_ID_PREFIX", "\"remote-loading:\"");
    ("REMOTE_EMPTY_TAB_ID_PREFIX", "\"remote-empty:\"");
    ("REMOTE_ERROR_TAB_ID_PREFIX", "\"remote-error:\"");
    ("OPENAI_CURATED_LOADING_DESCRIPTION", "\"This updates when OpenAI Curated plugins finish loading\"");
    ("WORKSPACE_SECTION_TAB_ORDER", "0");
    ("SHARED_WITH_ME_SECTION_TAB_ORDER", "1");
    ("SHARED_WITH_ME_LINK_SECTION_TAB_ORDER", "2");
    ("LOCAL_MARKETPLACE_TAB_ORDER", "3");
    ("OTHER_MARKETPLACE_TAB_ORDER", "4");
  ]
  let enums = [
    ("MarketplaceProduct", [
       "OpenAiCurated"; "Workspace"; "SharedWithMe"; "SharedWithMeLink";
       "Local"; "Other";
     ]);
  ]
  let structs = [
    ("PreferredLocalPluginSource", [
       "marketplace_path: AbsolutePathBuf"; "plugin_name: String"; "installed: bool"; "install_policy: PluginInstallPolicy";
     ]);
    ("RemoteMarketplaceSection", [
       "id: &'static str"; "label: &'static str"; "loading_tab_id: &'static str"; "loading_item_description: &'static str";
       "marketplace_names: &'static [&'static str]"; "show_empty_tab: bool"; "empty_item_name: &'static str"; "empty_item_description: &'static str";
       "tab_order: u8";
     ]);
    ("DelayedLoadingHeader", [
       "started_at: Instant"; "frame_requester: FrameRequester"; "animations_enabled: bool"; "loading_text: String";
       "note: Option<String>";
     ]);
    ("PluginDisclosureLine", [
       "line: Line<'static>";
     ]);
  ]
  let functions_in_order = [
    "from_marketplace"; "from_marketplace_parts"; "from_marketplace_name";
    "label"; "tab_order"; "is_by_openai";
    "fallback_tab"; "contains_marketplace"; "is_fallback_tab_id";
    "contains_tab_id"; "new"; "render";
    "desired_height"; "plugins_loading_popup_params"; "marketplace_add_loading_popup_params";
    "marketplace_remove_confirmation_popup_params"; "marketplace_remove_loading_popup_params"; "marketplace_upgrade_loading_popup_params";
    "plugin_detail_loading_popup_params"; "plugin_install_loading_popup_params"; "plugin_uninstall_loading_popup_params";
    "plugins_error_popup_params"; "marketplace_add_error_popup_params"; "marketplace_remove_error_popup_params";
    "plugin_detail_error_popup_params"; "plugins_popup_params"; "marketplace_add_tab";
    "plugin_detail_popup_params"; "plugin_selection_items"; "plugin_toggle_key_available";
    "plugins_popup_hint_line"; "plugin_detail_hint_line"; "plugins_header";
    "dedupe_plugin_entries"; "plugin_entry_preferred"; "preferred_local_plugin_sources";
    "plugin_detail_status_label"; "plugin_metadata_items"; "plugin_source_summary";
    "plugin_auth_policy_summary"; "plugin_version_summary"; "plugin_share_context_summary";
    "plugin_share_discoverability_label"; "plugin_share_creator_summary"; "plugin_share_principals_summary";
    "plugin_entries_for_marketplaces"; "sort_plugin_entries"; "marketplace_tab_id";
    "marketplace_tab_id_from_path"; "marketplace_tab_id_matching_saved_id"; "remote_section_marketplace_tab_id";
    "plugin_tab_id_matching_saved_id"; "merge_remote_marketplaces"; "is_personal_marketplace_path";
    "remote_section_loading_item"; "remote_section_error_item"; "plugin_remote_section_error";
    "remote_section_loading_tab"; "remote_section_empty_tab"; "remote_section_error_tab";
    "disambiguate_duplicate_tab_labels"; "marketplace_display_name"; "marketplace_is_user_configured";
    "marketplace_is_user_configured_git"; "plugin_display_name"; "plugin_brief_description";
    "plugin_brief_description_without_marketplace"; "plugin_status_label"; "plugin_location_for_marketplace";
    "plugin_detail_location"; "plugin_detail_request_for_entry"; "plugin_request_name";
    "plugin_remote_identity"; "plugin_uninstall_id"; "plugin_description";
    "plugin_detail_description"; "plugin_skill_summary"; "plugin_app_summary";
    "plugin_hook_summary"; "plugin_mcp_summary";
  ]
  let match_arms_in_order = [
    "REMOTE_WORKSPACE_MARKETPLACE_NAME";
    "| REMOTE_WORKSPACE_SHARED_WITH_ME_PRIVATE_MARKETPLACE_NAME";
    "REMOTE_WORKSPACE_SHARED_WITH_ME_UNLISTED_MARKETPLACE_NAME";
    "Self::OpenAiCurated";
    "Self::Workspace";
    "Self::SharedWithMe";
    "Self::SharedWithMeLink";
    "Self::Local";
    "Self::Other";
    "Self::OpenAiCurated | Self::Other";
    "PluginInstallPolicy::NotAvailable";
    "PluginInstallPolicy::Available";
    "PluginInstallPolicy::InstalledByDefault";
    "PluginSource::Local { .. }";
    "PluginSource::Git { url, ref_name, .. }";
    "Some(ref_name)";
    "None";
    "Some(version)";
    "PluginSource::Remote";
    "PluginAuthPolicy::OnInstall";
    "PluginAuthPolicy::OnUse";
    "PluginShareDiscoverability::Listed";
    "PluginShareDiscoverability::Unlisted";
    "PluginShareDiscoverability::Private";
    "(Some(name), Some(account_id))";
    "(Some(name), None)";
    "(None, Some(account_id))";
    "(None, None)";
    "count";
    "Some(path)";
    "Some(description)";
  ]
  let app_events_in_order = [
    "OpenMarketplaceRemoveLoading"; "FetchMarketplaceRemove"; "OpenPluginsList";
    "OpenMarketplaceAddPrompt"; "OpenMarketplaceRemoveConfirm"; "OpenPluginUninstallLoading";
    "FetchPluginUninstall"; "OpenPluginInstallLoading"; "FetchPluginInstall";
    "SetPluginEnabled"; "OpenPluginDetailLoading"; "FetchPluginDetail";
  ]
  let key_codes_in_order = [
    "Enter"; "Esc"; "Tab"; "Char";
  ]
  let wording = [
    "This updates when OpenAI Curated plugins finish loading";
    "OpenAI Curated";
    "Workspace";
    "Shared with me";
    "Shared with me (link)";
    "Local";
    "This updates when workspace plugins finish loading";
    "No workspace plugins available";
    "No workspace directory plugins are available";
    "This updates when shared plugins finish loading";
    "No shared plugins available";
    "No plugins have been shared with you";
    "Plugins";
    "Loading available plugins...";
    "This updates when the marketplace list is ready.";
    "Loading plugins...";
    "This updates when the marketplace list is ready";
    "Adding marketplace...";
    "This updates when marketplace installation completes";
    "Remove {marketplace_display_name} marketplace?";
    "This removes the configured marketplace from Codex.";
    "Remove marketplace";
    "Remove this marketplace from the available plugin list";
    "Back to plugins";
    "Keep this marketplace installed";
    "Removing {marketplace_display_name}...";
    "Removing marketplace...";
    "This updates when marketplace removal completes";
    "Upgrading {name} marketplace...";
    "Upgrading marketplaces...";
    "This updates when marketplace upgrade completes";
    "Loading details for {plugin_display_name}...";
    "Loading plugin details...";
    "This updates when plugin details load";
    "Installing {plugin_display_name}...";
    "Installing plugin...";
    "This updates when plugin installation completes";
    "Uninstalling {plugin_display_name}...";
    "Uninstalling plugin...";
    "This updates when the plugin removal completes";
    "Failed to load plugins.";
    "Plugin marketplace unavailable";
    "Marketplace add failed";
    "Failed to add marketplace from the provided source";
    "Try again";
    "Enter a marketplace source";
    "Return to the plugin list";
    "Failed to add marketplace.";
    "Marketplace removal failed";
    "Failed to remove the selected marketplace";
    "Review the confirmation prompt again";
    "Failed to remove marketplace.";
    "Plugin detail unavailable";
    "Failed to load plugin details.";
    "Add marketplace";
    "No marketplace plugins available";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/status_surfaces.rs (1425 upstream lines) ---- *)
(* Status-line and terminal-title rendering helpers for `ChatWidget`. *)
(*   Keeping this logic in a focused submodule makes the additive tit *)
(* le/status behavior easier to review without paging through the res *)
(* t of `chatwidget.rs`. *)
module Chatwidget_status_surfaces = struct
  let upstream_lines = 1425
  let constants = [
    ("TERMINAL_TITLE_SPINNER_INTERVAL", "Duration::from_millis(100)");
    ("TERMINAL_TITLE_ACTION_REQUIRED_INTERVAL", "Duration::from_secs(1)");
    ("TERMINAL_TITLE_ACTION_REQUIRED_PREFIX", "\"[ ! ] Action Required\"");
    ("TERMINAL_TITLE_ACTION_REQUIRED_PREFIX_HIDDEN", "\"[ . ] Action Required\"");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("StatusSurfaceSelections", [
       "status_line_items: Vec<StatusLineItem>"; "invalid_status_line_items: Vec<String>"; "terminal_title_items: Vec<TerminalTitleItem>"; "invalid_terminal_title_items: Vec<String>";
     ]);
    ("CachedProjectRootName", [
       "cwd: PathBuf"; "root_name: Option<String>";
     ]);
  ]
  let functions_in_order = [
    "uses_git_branch"; "uses_git_summary"; "visible_in_dot";
    "status_surface_selections"; "warn_invalid_status_line_items_once"; "warn_invalid_terminal_title_items_once";
    "sync_status_surface_shared_state"; "refresh_status_line_from_selections"; "clear_managed_terminal_title";
    "refresh_terminal_title_from_selections"; "refresh_status_surfaces"; "refresh_terminal_title";
    "has_actionable_question"; "terminal_title_requires_action"; "desired_program_status";
    "acknowledge_program_status"; "session_status_detail"; "terminal_title_shows_action_required";
    "terminal_title_text_for_selections"; "action_required_terminal_title_text"; "action_required_terminal_title_prefix_at";
    "terminal_title_shows_action_required_with_selections"; "terminal_title_animation_interval_with_selections"; "request_status_line_branch_refresh";
    "request_status_line_git_summary_refresh"; "status_line_items_with_invalids"; "configured_status_line_items";
    "terminal_title_items_with_invalids"; "configured_terminal_title_items"; "session_cwd";
    "server_local_workspace"; "has_preview_workspace"; "session_workspace_roots";
    "fork_parent_permissions"; "status_line_workspace_cwd"; "workspace_directory_display";
    "status_line_project_root_for_cwd"; "status_line_project_root_name_for_cwd"; "status_line_project_root_name";
    "terminal_title_project_name"; "sync_status_line_branch_state"; "pull_request_lookup";
    "sync_status_line_git_summary_state"; "request_status_line_branch"; "request_status_line_git_summary";
    "uses_workspace_headline"; "request_status_line_workspace_headline_if_due"; "status_line_workspace_headline_should_fetch";
    "refresh_status_line_if_workspace_headline_due"; "is_pending_workspace_headline"; "set_status_line_workspace_headline";
    "status_line_value_for_item"; "status_line_pull_request_url"; "status_surface_preview_value_for_item";
    "terminal_title_value_for_item"; "status_model_display_name"; "accepted_reasoning_effort";
    "reasoning_display_name"; "model_with_reasoning_display_name"; "processing_tier_display_name";
    "run_state_status_text"; "status_line_config_profile"; "terminal_title_spinner_text_at";
    "terminal_title_spinner_frame_at"; "terminal_title_uses_activity"; "terminal_title_has_active_progress";
    "should_animate_terminal_title_spinner"; "should_animate_terminal_title_action_required"; "should_animate_terminal_title_spinner_with_selections";
    "terminal_title_task_progress"; "status_surface_thread_label"; "truncate_terminal_title_part";
    "five_hour_status_window"; "weekly_status_window"; "find_codex_window";
    "find_primary_codex_window"; "secondary_window_with_label_when_weekly_is_available"; "non_weekly_primary_window";
    "non_weekly_secondary_window_when_primary_is_weekly"; "matches_window_label";
  ]
  let match_arms_in_order = [
    "Some(title)";
    "Ok(SetTerminalTitleResult::Applied)";
    "Ok(SetTerminalTitleResult::NoVisibleContent)";
    "Err(err)";
    "None";
    "ConfigLayerSource::Project { dot_codex_folder }";
    "StatusLineItem::ModelName";
    "StatusLineItem::ModelWithReasoning";
    "StatusLineItem::Reasoning";
    "StatusLineItem::Profile";
    "StatusLineItem::Provider";
    "StatusLineItem::CurrentDir";
    "StatusLineItem::ProjectRoot";
    "StatusLineItem::Hostname";
    "StatusLineItem::GitBranch";
    "StatusLineItem::PullRequestNumber";
    "StatusLineItem::BranchChanges";
    "StatusLineItem::Status";
    "StatusLineItem::Permissions";
    "StatusLineItem::ApprovalMode";
    "StatusLineItem::UsedTokens";
    "StatusLineItem::ContextRemaining";
    "StatusLineItem::ContextUsed";
    "StatusLineItem::FiveHourLimit";
    "StatusLineItem::WeeklyLimit";
    "StatusLineItem::CodexVersion";
    "StatusLineItem::ContextWindowSize";
    "StatusLineItem::TotalInputTokens";
    "StatusLineItem::TotalOutputTokens";
    "StatusLineItem::ThreadCredits";
    "StatusLineItem::EstimatedThreadCost";
    "StatusLineItem::SessionId";
    "StatusLineItem::FastMode";
    "StatusLineItem::Daybreak";
    "StatusLineItem::RawOutput";
    "StatusLineItem::ThreadName";
    "StatusLineItem::ThreadTitle";
    "StatusLineItem::WorkspaceHeadline";
    "StatusLineItem::TaskProgress";
    "StatusSurfacePreviewItem::AppName";
    "StatusSurfacePreviewItem::ProjectName";
    "StatusSurfacePreviewItem::ProjectRoot";
    "StatusSurfacePreviewItem::Status";
    "StatusSurfacePreviewItem::TaskProgress";
    "StatusSurfacePreviewItem::CurrentDir";
    "StatusSurfacePreviewItem::Hostname";
    "StatusSurfacePreviewItem::ThreadName";
    "StatusSurfacePreviewItem::ThreadTitle";
    "StatusSurfacePreviewItem::GitBranch";
    "StatusSurfacePreviewItem::PullRequestNumber";
    "StatusSurfacePreviewItem::BranchChanges";
    "StatusSurfacePreviewItem::Permissions";
    "StatusSurfacePreviewItem::ApprovalMode";
    "StatusSurfacePreviewItem::ContextRemaining";
    "StatusSurfacePreviewItem::ContextUsed";
    "StatusSurfacePreviewItem::FiveHourLimit";
    "StatusSurfacePreviewItem::WeeklyLimit";
    "StatusSurfacePreviewItem::CodexVersion";
    "StatusSurfacePreviewItem::ContextWindowSize";
    "StatusSurfacePreviewItem::UsedTokens";
    "StatusSurfacePreviewItem::TotalInputTokens";
    "StatusSurfacePreviewItem::TotalOutputTokens";
    "StatusSurfacePreviewItem::ThreadCredits";
    "StatusSurfacePreviewItem::EstimatedThreadCost";
    "StatusSurfacePreviewItem::SessionId";
    "StatusSurfacePreviewItem::FastMode";
    "StatusSurfacePreviewItem::Daybreak";
    "StatusSurfacePreviewItem::RawOutput";
    "StatusSurfacePreviewItem::WorkspaceHeadline";
    "StatusSurfacePreviewItem::Model";
    "StatusSurfacePreviewItem::ModelWithReasoning";
    "StatusSurfacePreviewItem::Reasoning";
    "StatusSurfacePreviewItem::Profile";
    "StatusSurfacePreviewItem::Provider";
    "TerminalTitleItem::AppName";
    "TerminalTitleItem::Project";
    "TerminalTitleItem::CurrentDir";
    "TerminalTitleItem::Spinner";
    "TerminalTitleItem::Status";
    "TerminalTitleItem::Thread";
    "TerminalTitleItem::ThreadName";
    "TerminalTitleItem::GitBranch";
    "TerminalTitleItem::ContextRemaining";
    "TerminalTitleItem::ContextUsed";
    "TerminalTitleItem::FiveHourLimit";
    "TerminalTitleItem::WeeklyLimit";
    "TerminalTitleItem::CodexVersion";
    "TerminalTitleItem::UsedTokens";
    "TerminalTitleItem::TotalInputTokens";
    "TerminalTitleItem::TotalOutputTokens";
    "TerminalTitleItem::ThreadCredits";
    "TerminalTitleItem::EstimatedThreadCost";
    "TerminalTitleItem::SessionId";
    "TerminalTitleItem::FastMode";
    "TerminalTitleItem::Daybreak";
    "TerminalTitleItem::Model";
    "TerminalTitleItem::ModelWithReasoning";
    "TerminalTitleItem::Reasoning";
    "TerminalTitleItem::TaskProgress";
    "Some(frame)";
    "Some(limit)";
    "\"read-only\"";
    "\"workspace-write\"";
    "Ok(item)";
    "Err(_)";
  ]
  let app_events_in_order = [
    "StatusLineBranchUpdated"; "StatusLineGitSummaryUpdated"; "RefreshStatusLineWorkspaceHeadline";
  ]
  let wording = [
    "[ ! ] Action Required";
    "[ . ] Action Required";
    "Ignored invalid status line {label}: {}.";
    "Ignored invalid terminal title {label}: {}.";
    "failed to clear terminal title";
    "failed to set terminal title";
    "Working";
    "failed to fetch workspace headline";
    "No changes";
    "Permissions unknown";
    "Approval mode unknown";
    "Context {remaining}% left";
    "Context {used}% used";
    "Standard";
    "Daybreak on";
    "Daybreak off";
    "raw output";
    "Flex";
    "Tasks {completed}/{total}";
    "Read Only";
    "Workspace";
    "Full Access";
    "Custom permissions";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/user_messages.rs (1309 upstream lines) ---- *)
(* User-message models and helpers for the chat widget.  The app-serv *)
(* er preserves user input as structured chunks, while chat history r *)
(* enders a single prompt row. This module owns the draft/message dat *)
(* a models, merge/remap behavior, display projection, and the small  *)
(* compare key used to suppress duplica *)
module Chatwidget_user_messages = struct
  let upstream_lines = 1309
  let constants : (string * string) list = []
  let enums = [
    ("UserMessageHistoryRecord", [
       "UserMessageText"; "Override";
     ]);
    ("ShellEscapePolicy", [
       "Allow"; "Disallow";
     ]);
    ("UserMessageSource", [
       "StartupPrompt"; "Prompt"; "InlinePlan"; "DirectEnter";
       "QuestionAnswer"; "SafetyRecourse";
     ]);
    ("MessageDelivery", [
       "RestoreIfInterrupted"; "HeldSteer"; "RetrySteer"; "AwaitingAttachment";
       "Unsent"; "AwaitingDispatch"; "Unconfirmed";
     ]);
    ("QueueDrain", [
       "Continue"; "Stop";
     ]);
    ("MentionProjection", [
       "Unchanged"; "Cloud";
     ]);
  ]
  let structs = [
    ("UserMessage", [
       "text: String"; "local_images: Vec<LocalImageAttachment>"; "remote_image_urls: Vec<Arc<str>>"; "text_elements: Vec<TextElement>";
       "mention_bindings: Vec<MentionBinding>";
     ]);
    ("UserMessageHistoryOverride", [
       "text: String"; "text_elements: Vec<TextElement>";
     ]);
    ("QueuedUserMessage", [
       "user_message: UserMessage"; "prepared_images: Option<Vec<UserInput>>"; "action: QueuedInputAction"; "delivery: MessageDelivery";
       "protect_draft_on_recall: bool"; "legacy_steer_turn: Option<String>"; "pending_pastes: Vec<(String, String)>"; "source: UserMessageSource";
     ]);
    ("ThreadComposerState", [
       "text: String"; "command_prefix: CommandPrefixHandling"; "disconnected_command: Option<crate::bottom_pane::DisconnectedCommandState>"; "local_images: Vec<LocalImageAttachment>";
       "remote_image_urls: Vec<Arc<str>>"; "text_elements: Vec<TextElement>"; "mention_bindings: Vec<MentionBinding>"; "pending_pastes: Vec<(String, String)>";
     ]);
    ("ThreadInputState", [
       "provider_error: Option<codex_app_server_protocol::ModelProviderError>"; "questions: Option<crate::bottom_pane::QuestionState>"; "pending_thread_settings: Option<codex_app_server_protocol::ThreadSettingsUpdatedNotif"; "initial_user_message: Option<UserMessage>";
       "startup_submission: Option<super::startup_submission::StartupSubmission>"; "composer: Option<ThreadComposerState>"; "safety_buffering_prompt: Option<UserMessage>"; "safety_buffering_source: UserMessageSource";
       "pending_steers: VecDeque<PendingSteer>"; "rejected_steers_queue: VecDeque<UserMessage>"; "rejected_steer_sources: VecDeque<UserMessageSource>"; "rejected_steer_history_records: VecDeque<UserMessageHistoryRecord>";
       "queued_user_messages: VecDeque<QueuedUserMessage>"; "queued_user_message_history_records: VecDeque<UserMessageHistoryRecord>"; "recovered_queue: bool"; "recovered_answers: bool";
       "reconnect_pending: bool"; "user_turn_pending_start: bool"; "pending_user_message_client_id: Option<String>"; "submit_pending_steers_after_interrupt: bool";
       "current_collaboration_mode: CollaborationMode"; "active_collaboration_mask: Option<CollaborationModeMask>"; "effort_before_persistent: HashMap<super::ModeKind, ReasoningEffortConfig>"; "plan_mode_reasoning_effort: Option<ReasoningEffortConfig>";
       "status_surface_overrides: StatusSurfaceOverrides"; "task_running: bool"; "agent_turn_running: bool"; "input_turn_id: Option<String>";
     ]);
    ("ThreadInputStateRestoreMode", [
       "preserve_in_flight_turn: bool";
     ]);
    ("PendingSteer", [
       "client_id: String"; "admitted_turn_id: Option<String>"; "retry_on_interrupt: bool"; "needs_confirmation: bool";
       "optimistically_rendered: bool"; "user_message: UserMessage"; "history_record: UserMessageHistoryRecord"; "source: UserMessageSource";
       "compare_key: PendingSteerCompareKey";
     ]);
    ("UserMessageDisplay", [
       "message: String"; "replies: Vec<crate::async_question_reply::AsyncQuestionReply>"; "remote_image_urls: Vec<Arc<str>>"; "local_images: Vec<PathBuf>";
       "text_elements: Vec<TextElement>";
     ]);
    ("PendingSteerCompareKey", [
       "message: String"; "image_count: usize";
     ]);
  ]
  let functions_in_order = [
    "has_literal_prefix_on_recall"; "steer_turn_id"; "is_unconfirmed";
    "unconfirmed_user_message_id"; "new"; "into_user_message";
    "from"; "deref"; "has_content";
    "retain_task_mentions"; "prepend_prefix"; "for_retry";
    "create_initial_user_message"; "append_text_with_rebased_elements"; "app_server_text_elements";
    "build_placeholder_mapping"; "remap_placeholders_in_text"; "remap_colliding_paste_placeholders";
    "remap_placeholders_for_message_and_history_record"; "remap_placeholders_for_message"; "remap_user_messages_with_history_records";
    "merge_user_messages"; "merge_remapped_user_messages"; "user_message_for_restore";
    "user_message_preview_text"; "user_message_display_for_history"; "merge_user_messages_with_history_record";
    "editable_reply_text"; "annotate"; "annotate_mention_element";
    "mention_bindings_from_user_inputs"; "recalled_mentions"; "mention_projection";
    "user_message_display_from_parts"; "pending_steer_compare_key_from_items"; "user_message_display_from_inputs";
    "display_with_recalled_spans"; "remove_confirmed_queued_messages"; "reconcile_reopened_queue";
    "reconcile_confirmed_messages"; "has_unsent_input"; "has_unconfirmed_messages";
  ]
  let match_arms_in_order = [
    "QueuedInputAction::Literal";
    "QueuedInputAction::Plain";
    "| QueuedInputAction::RunShell";
    "| MessageDelivery::RetrySteer { turn_id, .. }";
    "MessageDelivery::Unconfirmed(id)";
    "MessageDelivery::AwaitingDispatch(receipt)";
    "| MessageDelivery::RetrySteer { client_id, .. }";
    "| MessageDelivery::AwaitingAttachment(_)";
    "record";
    "| None";
    "UserMessageHistoryRecord::UserMessageText";
    "UserMessageHistoryRecord::Override(_)";
    "UserMessageHistoryRecord::Override(_) if message.text.is_empty()";
    "| UserMessageHistoryRecord::UserMessageText";
    "UserInput::Text { text, .. }";
    "UserInput::Skill { name, path }";
    "UserInput::Mention { name, path }";
    "| UserInput::LocalAudio { .. }";
    "UserInput::Image { .. } | UserInput::LocalImage { .. }";
    "| UserInput::Mention { .. }";
    "UserInput::LocalImage { path, .. }";
    "MessageDelivery::Unsent";
    "MessageDelivery::RestoreIfInterrupted(ids)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "[Pasted Content {} chars]";
    "audio user inputs are not supported by the TUI and will be omitted";
    "file-backed image inputs are not supported by the TUI and will be omitted";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/input_restore.rs (1272 upstream lines) ---- *)
(* Input queue restore and thread-input snapshot behavior for `ChatWi *)
(* dget`. *)
module Chatwidget_input_restore = struct
  let upstream_lines = 1272
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "picker_usage_mut"; "take_kill_buffer_snapshot"; "restore_kill_buffer_snapshot";
    "composer_draft_snapshot"; "restore_cloud_switch_draft"; "restore_startup_draft";
    "has_pending_protected_request"; "restore_startup_draft_when_ready"; "set_initial_user_message_submit_suppressed";
    "submit_initial_user_message_if_pending"; "dispatch_initial_user_message"; "pop_next_queued_user_message";
    "pop_latest_queued_composer_state"; "enqueue_rejected_steer"; "enqueue_rejected_steer_by_id";
    "on_interrupted_server_turn"; "on_interrupted_turn"; "on_interrupted_turn_with_id";
    "show_interrupt"; "recover_interrupted_input"; "needs_cloud_receipt_scan";
    "cloud_steer_turns"; "hold_cloud_steer_retry"; "record_cloud_interrupt";
    "restore_interrupted_cloud_queue"; "drain_pending_messages_for_restore"; "drain_queued_messages_for_restore";
    "restore_user_message_to_composer"; "restore_user_message_with_shell_policy"; "composer_state_with_user_message";
    "restore_composer_state"; "composer_state_from_user_message"; "capture_thread_input_state";
    "update_input_collaboration_mode"; "restore_thread_input_state"; "pause_input_for_resume_handoff";
    "set_queue_autosend_suppressed";
  ]
  let match_arms_in_order = [
    "Some(id)";
    "None";
    "TurnAbortReason::BudgetLimited";
    "TurnAbortReason::Interrupted";
    "MessageDelivery::RestoreIfInterrupted(ids) if retry";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "received active-turn-not-steerable error without a matching pending steer";
    "Model interrupted to submit steer instructions.";
    "Interrupted.";
    "Interrupted. Send a follow-up to continue.";
    "Goal budget reached - the turn was stopped.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/plugins.rs (1127 upstream lines) ---- *)
module Chatwidget_plugins = struct
  let upstream_lines = 1127
  let constants = [
    ("PLUGINS_CHECK_VIEW_ID", "\"plugins-check\"");
    ("PLUGINS_SELECTION_VIEW_ID", "\"plugins-selection\"");
    ("ALL_PLUGINS_TAB_ID", "\"all-plugins\"");
    ("ADD_MARKETPLACE_TAB_ID", "\"add-marketplace\"");
  ]
  let enums = [
    ("PluginsCacheState", [
       "Uninitialized"; "Loading"; "Ready"; "Failed";
     ]);
  ]
  let structs = [
    ("PluginChoice", [
       "cwd: PathBuf"; "id: String"; "enabled: bool";
     ]);
    ("PluginListFetchState", [
       "check_request: Option<(uuid::Uuid, ThreadId, PathUri)>"; "cache_cwd: Option<PathBuf>"; "in_flight_cwd: Option<PathBuf>"; "vertical_section_requested: bool";
     ]);
    ("PluginInstallAuthFlowState", [
       "plugin_display_name: String"; "next_app_index: usize";
     ]);
  ]
  let functions_in_order = [
    "add_plugins_output"; "on_plugins_checked"; "show_plugins";
    "on_plugins_loaded"; "on_plugin_remote_sections_loaded"; "prefetch_plugins";
    "on_plugins_list_fetch_started"; "plugins_cache_for_current_cwd"; "open_plugins_loading_popup";
    "open_plugins_popup"; "open_plugins_list"; "open_marketplace_add_prompt";
    "open_marketplace_add_loading_popup"; "open_marketplace_upgrade_loading_popup"; "open_marketplace_remove_confirmation";
    "open_marketplace_remove_loading_popup"; "open_plugin_detail_loading_popup"; "open_plugin_install_loading_popup";
    "open_plugin_uninstall_loading_popup"; "on_plugin_detail_loaded"; "on_plugin_install_loaded";
    "on_marketplace_add_loaded"; "on_marketplace_remove_loaded"; "on_marketplace_upgrade_loaded";
    "handle_plugins_popup_key_event"; "track_plugin_toggle"; "on_plugin_enabled_set";
    "plugin_list_is_active"; "refresh_plugin_toggles"; "on_plugin_uninstall_loaded";
    "advance_plugin_install_auth_flow"; "abandon_plugin_install_auth_flow"; "open_plugin_install_auth_popup";
    "plugin_install_auth_popup_params"; "plugin_install_auth_app_is_installed"; "finish_plugin_install_auth_flow";
    "refresh_plugins_popup_if_open"; "set_plugin_enabled";
  ]
  let match_arms_in_order = [
    "Ok(enabled)";
    "Err(err)";
    "PluginsCacheState::Ready(response)";
    "PluginsCacheState::Failed(err)";
    "PluginsCacheState::Loading | PluginsCacheState::Uninitialized";
    "Ok(response)";
    "PluginsCacheState::Ready(current_response)";
    "| PluginsCacheState::Failed(_)";
    "Err(_)";
    "Some(installed_root)";
    "None";
    "Ok(_response)";
    "super::connectors::ConnectorsCacheState::Ready(snapshot)";
  ]
  let app_events_in_order = [
    "CheckPlugins"; "FetchPluginsList"; "OpenMarketplaceAddLoading";
    "FetchMarketplaceAdd"; "OpenMarketplaceUpgradeLoading"; "FetchMarketplaceUpgrade";
    "OpenUrlInBrowser"; "PluginInstallAuthAdvance"; "PluginInstallAuthAbandon";
  ]
  let key_codes_in_order = [
    "Char";
  ]
  let wording = [
    "Could not check plugin availability: {err}";
    "Plugins are disabled.";
    "Enable the plugins feature to use /plugins.";
    "Add marketplace";
    "owner/repo, git URL, or local marketplace path";
    "Examples: owner/repo, git URL, ./marketplace";
    "Installed {plugin_display_name} plugin.";
    "No additional app authentication is required.";
    "{} app(s) still need authentication: {app_names}";
    "Marketplace {} is already added.";
    "Added marketplace {}.";
    "Marketplace root: {}";
    "Removed marketplace {marketplace_display_name}.";
    "Removed marketplace config for {}.";
    "No configured Git marketplaces to upgrade.";
    "Only configured Git marketplaces can be upgraded.";
    "Marketplace {} is already up to date.";
    "Checked {selected_count} marketplaces; all are already up to date.";
    "Upgraded {upgraded_count} {noun}.";
    "Updated roots: {}";
    "Failed to upgrade {error_count} {noun}: {}";
    "Failed to update plugin config for {plugin_id}: {err}";
    "Uninstalled {plugin_display_name} plugin.";
    "Bundled apps remain installed.";
    "Already installed in this session.";
    "Install the required Apps in ChatGPT to continue:";
    "Plugins";
    "{} plugin installed.";
    "App setup {current}/{total}: {}";
    "Manage on ChatGPT";
    "Install on ChatGPT";
    "Open the ChatGPT app management page";
    "Open the app page in your browser";
    "ChatGPT apps link unavailable";
    "This app did not provide an install/manage URL";
    "Continue";
    "This app is already installed";
    "Advance to the next app";
    "I've installed it";
    "Trust your confirmation and continue to the next app";
    "Continue without waiting for refresh to complete";
    "Skip remaining app setup";
    "Stop this follow-up flow for this plugin";
    "Abandon remaining required app setup";
    "Skipped remaining app setup for {} plugin.";
    "The plugin may not be usable until required apps are installed.";
    "Completed app setup flow for {} plugin.";
    "You can now continue managing plugins from /plugins.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/replay.rs (1033 upstream lines) ---- *)
(* Thread replay rendering for `ChatWidget`.  This module rehydrates  *)
(* turns and items into transcript state while avoiding live-only sid *)
(* e effects. An in-progress snapshot does not carry reasoning comple *)
(* tion state: keep its trailing reasoning provisional until live eve *)
(* nts identify the next item. *)
module Chatwidget_replay = struct
  let upstream_lines = 1033
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("CloudReplayCorrections", [
       "steer_receipts: crate::app_server_session::CloudSteerReceipts"; "local_fragments: HashMap<String, Option<codex_app_server_protocol::ThreadItem"; "discarded_fragments: HashMap<String, (String, Option<String>)>"; "items: std::collections::HashSet<String>";
       "previously_running: Option<String>";
     ]);
    ("CloudReplayBoundary", [
       "copy_position: Option<(usize, usize)>"; "last_prompt: usize"; "legacy_echo: Option<String>"; "last: Option<usize>";
       "active_turn: Option<&'a str>"; "seen: &'a std::collections::HashSet<String>"; "corrected: &'a CloudReplayCorrections";
     ]);
  ]
  let functions_in_order = [
    "admitted_turn_id"; "has_rendered_cloud_text"; "remember_older_cloud_reply";
    "restore_active_reasoning_item"; "recover_resumed_reasoning"; "prepare_assistant_message";
    "interrupted_cloud_order"; "flushed_cloud_replies"; "replay_cloud_recovery";
    "replay_backend_thread_turns"; "replay_thread_turns"; "replay_turns";
    "replay_thread_item"; "handle_thread_item";
  ]
  let match_arms_in_order = [
    "ServerNotification::ReasoningSummaryTextDelta(delta)";
    "ServerNotification::ReasoningTextDelta(delta)";
    "ServerNotification::ReasoningSummaryPartAdded(part)";
    "ThreadItemPayload::AgentMessage { id, .. }";
    "ThreadItemPayload::Reasoning { id, .. }";
    "item";
    "ThreadItemPayload::Plan { text, .. }";
    "} if from_replay";
    "ThreadItemPayload::WebSearch(item)";
    "ThreadItemPayload::ImageView { id, path, path_uri }";
    "ThreadItemPayload::ImageGeneration(item)";
    "ThreadItemPayload::EnteredReviewMode { review, .. }";
    "ThreadItemPayload::ExitedReviewMode { .. }";
    "ThreadItemPayload::ContextCompaction { id }";
    "ThreadItemPayload::FunctionCallOutput { .. }";
    "ThreadItemPayload::HookPrompt { .. }";
    "ThreadItemPayload::Sleep(_)";
  ]
  let app_events_in_order = [
    "DiscardCloudFragment";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/streaming.rs (1028 upstream lines) ---- *)
(* Streaming transcript updates for `ChatWidget`.  This module owns a *)
(* ssistant, plan, and reasoning deltas, including stream-tail cells, *)
(*  commit ticks, and interrupt deferral. *)
module Chatwidget_streaming = struct
  let upstream_lines = 1028
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "streamed_message_matches_completed"; "visualizations"; "refresh_reasoning_heading";
    "on_reasoning_item_started"; "restore_reasoning_status_header"; "flush_answer_and_plan_streams";
    "flush_answer_stream_with_separator"; "flush_answer_stream"; "finish_answer_stream";
    "streamed_answers"; "stream_controllers_idle"; "maybe_restore_status_indicator_after_stream_idle";
    "side_draft"; "side_work"; "finalize_completed_assistant_message";
    "on_agent_message_delta"; "on_plan_delta"; "on_plan_item_completed";
    "replace_reasoning_parts"; "on_agent_reasoning_delta"; "on_agent_reasoning_final";
    "on_reasoning_section_break"; "on_stream_error"; "cloud_response_order";
    "reconcile_corrected_cloud_copy"; "on_agent_message_item_completed"; "on_commit_tick";
    "run_commit_tick"; "run_catch_up_commit_tick"; "run_commit_tick_with_scope";
    "flush_interrupt_queue"; "flush_interrupt_activity"; "defer_or_handle";
    "handle_stream_finished"; "handle_streaming_delta"; "active_cell_is_stream_tail";
    "has_active_stream_tail"; "sync_active_stream_tail"; "clear_active_stream_tail";
  ]
  let match_arms_in_order = [
    "| ConsolidationScrollbackReflow::VerifyTableRows";
    "| ConsolidationScrollbackReflow::IfResizeReflowRan";
    "Some(active)";
    "None";
    "Ok(())";
    "Err(cell)";
    "AgentMessageContent::Text { text }";
    "Some(MessagePhase::FinalAnswer) | None";
    "Some(MessagePhase::Commentary | MessagePhase::PartialAnswer)";
  ]
  let app_events_in_order = [
    "ConsolidateProposedPlan"; "ConsolidateAgentMessage"; "StopCommitAnimation";
    "StartCommitAnimation"; "CorrectFlushedAgentMessage"; "SyncThreadGitBranch";
  ]
  let wording = [
    "Working";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/interaction.rs (1004 upstream lines) ---- *)
(* Key routing and composer-adjacent UI interaction for `ChatWidget`. *)
module Chatwidget_interaction = struct
  let upstream_lines = 1004
  let constants = [
    ("REVIEW_STEER_UNAVAILABLE_MESSAGE", "\"Steer messages aren't supported during /review. Press Ctrl+C now to cancel the review.\"");
  ]
  let enums = [
    ("KeyEventAction", [
       "None"; "DotSubmitted"; "CopyLastResponse"; "PasteImage";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "current_patch_approval"; "clear_composer_selection"; "end_composer_drag";
    "cancel_composer_primary"; "copy_composer_selection"; "copy_composer_selection_on_release";
    "set_composer_cursor"; "handle_composer_mouse"; "clipboard_paste_target";
    "prepare_composer_mouse"; "agents_navigation_key_available"; "cancel_vim_count";
    "keymap_contexts"; "set_key_chord_pending"; "take_key_chord_reset";
    "suppress_current_view_key_until_release"; "inherit_view_transition_key_guard"; "set_view_transition_key_guard";
    "resume_task_input"; "protect_modal_from_held_activation_key"; "consume_view_transition_key_event";
    "handle_key_event"; "set_new_backend_control"; "can_choose_new_backend";
    "visible_new_backend_control"; "interrupts_acknowledged_steer"; "ignore_late_interrupt";
    "handle_key_event_with_activation_key"; "can_attach_clipboard_image"; "attach_clipboard_images";
    "attach_images"; "composer_text_revision"; "composer_text_with_pending";
    "apply_external_edit"; "external_editor_state"; "set_external_editor_state";
    "set_footer_hint_override"; "dismiss_provider_view"; "show_selection_view";
    "show_bottom_pane_view"; "take_active_view"; "replace_bottom_pane_view_if_present";
    "selected_index_for_present_view"; "selected_index_for_active_view"; "replace_selection_view_if_present";
    "shortcut_overlay_visible"; "shortcut_guide_is_keyboard"; "handle_shortcut_guide_event";
    "no_modal_or_popup_active"; "complete_deferred_mention"; "completion_can_yield_focus";
    "can_launch_external_editor"; "can_run_ctrl_l_clear_now"; "prepare_last_response_copy";
    "show_selection_copy_result"; "show_copy_result"; "last_agent_markdown_text";
    "show_rename_prompt"; "apply_thread_name_suggestion"; "ensure_thread_rename_allowed";
    "handle_paste"; "is_in_paste_burst"; "flush_pending_composer_input";
    "handle_paste_burst_tick"; "prepare_typing_preview"; "finish_typing_preview";
    "handle_handoff_paste_tick"; "finish_paste_burst_tick"; "on_ctrl_c";
    "is_ctrl_d_press"; "on_ctrl_d"; "quit_shortcut_active_for";
    "arm_quit_shortcut"; "is_cancellable_work_active"; "is_agent_turn_running";
    "is_active_goal_turn_running"; "pause_active_goal_for_interrupt";
  ]
  let match_arms_in_order = [
    "key if Self::is_ctrl_d_press(key)";
    "&& self.bottom_pane.no_modal_or_popup_active()";
    "Some(message)";
    "None";
  ]
  let app_events_in_order = [
    "CycleNewConversationBackend"; "ChooseCloudEnvironment"; "FollowTranscript";
    "InsertHistoryCell"; "SuggestThreadName"; "SetThreadGoalStatus";
  ]
  let key_codes_in_order = [
    "Char"; "Esc"; "BackTab";
  ]
  let wording = [
    "Message received. Ignored one interrupt.";
    "Steer messages aren't supported during /review. Press Ctrl+C now to cancel the review.";
    "Ctrl+L is disabled while a task is in progress.";
    "No agent response to copy";
    "Rename thread";
    "Name thread";
    "Type a name and press Enter";
    "Thread name cannot be empty.";
    "Generating a title suggestion…";
    "Suggested from this conversation";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/protocol.rs (985 upstream lines) ---- *)
module Chatwidget_protocol = struct
  let upstream_lines = 985
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_awaiting_cloud_turn"; "uses_cloud_stream_keys"; "on_keyed_agent_message_delta";
    "apply_parked_notification"; "handle_server_notification"; "handle_turn_completed_notification";
    "handle_item_started_notification"; "handle_item_completed_notification"; "final_agent_message";
    "needs_agent_message";
  ]
  let match_arms_in_order = [
    "ServerNotification::TurnStarted(n)";
    "ServerNotification::TurnCompleted(n)";
    "ServerNotification::McpServerOauthLoginCompleted(notification)";
    "ServerNotification::ThreadTokenUsageUpdated(notification)";
    "ServerNotification::ThreadNameUpdated(notification)";
    "Ok(thread_id)";
    "Err(err)";
    "ServerNotification::ThreadGoalUpdated(notification)";
    "ServerNotification::ThreadGoalCleared(notification)";
    "ServerNotification::ThreadSettingsUpdated(notification)";
    "ServerNotification::ThreadStatusChanged(notification)";
    "ServerNotification::TurnStarted(notification)";
    "ServerNotification::TurnCompleted(notification)";
    "ServerNotification::ItemStarted(notification)";
    "ServerNotification::McpToolCallProgress(progress)";
    "ServerNotification::ItemCompleted(notification)";
    "ServerNotification::AgentMessageDelta(notification)";
    "ServerNotification::PlanDelta(notification)";
    "ServerNotification::ReasoningSummaryTextDelta(notification)";
    "ServerNotification::ReasoningTextDelta(notification)";
    "ServerNotification::ReasoningSummaryPartAdded(notification)";
    "ServerNotification::TerminalInteraction(notification)";
    "ServerNotification::CommandExecutionOutputDelta(notification)";
    "ServerNotification::FileChangeOutputDelta(notification)";
    "ServerNotification::TurnDiffUpdated(notification)";
    "ServerNotification::TurnPlanUpdated(notification)";
    "TurnPlanStepStatus::Pending";
    "TurnPlanStepStatus::InProgress";
    "TurnPlanStepStatus::Completed";
    "ServerNotification::HookStarted(notification)";
    "ServerNotification::HookCompleted(notification)";
    "ServerNotification::Error(notification)";
    "ServerNotification::SkillsChanged(_)";
    "ServerNotification::ModelRerouted(_)";
    "ServerNotification::ModelVerification(notification)";
    "ServerNotification::ModelSafetyBufferingUpdated(notification)";
    "ServerNotification::TurnModerationMetadata(notification)";
    "ServerNotification::AuthRecoveryStarted(notification)";
    "ServerNotification::AuthRecoveryCompleted(notification)";
    "ServerNotification::Warning(notification)";
    "ServerNotification::GuardianWarning(notification)";
    "ServerNotification::StrictReviewRequired(_)";
    "ServerNotification::DeprecationNotice(notification)";
    "ServerNotification::ConfigWarning(notification)";
    "ServerNotification::McpServerStatusUpdated(notification)";
    "ServerNotification::ItemGuardianApprovalReviewStarted(notification)";
    "ServerNotification::ItemGuardianApprovalReviewCompleted(notification)";
    "ServerNotification::ThreadClosed(_)";
    "ServerNotification::ThreadRealtimeStarted(_)";
    "ServerNotification::ThreadRealtimeTranscriptDelta(notification)";
    "ServerNotification::ThreadRealtimeTranscriptDone(notification)";
    "ServerNotification::ThreadRealtimeError(notification)";
    "ServerNotification::ThreadRealtimeClosed(notification)";
    "| ServerNotification::ThreadProjectUpdated(_)";
    "ServerNotification::ContextCompacted(_)";
    "TurnStatus::Completed";
    "TurnStatus::Interrupted";
    "TurnStatus::Failed";
    "TurnStatus::InProgress";
    "} if replay_kind.is_none()";
    "ThreadItemPayload::FileChange { id: _, changes, .. }";
    "ThreadItemPayload::WebSearch(item)";
    "ThreadItemPayload::ImageGeneration(_)";
    "item";
  ]
  let app_events_in_order = [
    "InsertHistoryCell";
  ]
  let wording = [
    "Signed in to {}.";
    "MCP sign-in failed.";
    "ignoring app-server ThreadNameUpdated with invalid thread_id";
    "Reconnecting...";
    "Server is busy, reconnecting {attempt}";
    "Automatic approval review approved (";
    "This request requires additional safety checks, some tool calls might take extra time";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/settings.rs (957 upstream lines) ---- *)
(* Runtime settings state and model/collaboration coordination for `C *)
(* hatWidget`. *)
module Chatwidget_settings = struct
  let upstream_lines = 957
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_daybreak_enabled"; "daybreak_uses_api_key_auth"; "daybreak_feature_enabled";
    "daybreak_account_eligible"; "model_requires_daybreak"; "catalog_requires_daybreak";
    "daybreak_enabled_for_model"; "daybreak_command_description"; "set_approval_policy";
    "set_permission_profile_from_session_snapshot"; "set_permission_profile_with_active_profile"; "set_permission_network";
    "set_windows_sandbox_mode"; "set_feature_enabled"; "set_approvals_reviewer";
    "set_plan_mode_reasoning_effort"; "set_reasoning_effort"; "status_account_display";
    "model_catalog"; "on_account_email_loaded"; "current_plan_type";
    "has_chatgpt_account"; "has_codex_backend_auth"; "invalidate_plugin_inventory";
    "invalidate_account_state"; "update_account_state"; "set_tui_theme";
    "set_model"; "queue_unavailable_daybreak_disable"; "should_disable_daybreak";
    "current_model"; "set_local_worktree_operations"; "sync_worktrees_enabled";
    "sync_plugins_command_enabled"; "sync_goal_command_enabled"; "sync_mentions_v2_enabled";
    "current_model_supports_images"; "sync_image_paste_enabled"; "image_inputs_not_supported_message";
    "current_collaboration_mode"; "current_reasoning_effort"; "on_thread_settings_updated";
    "active_collaboration_mode_kind"; "is_session_configured"; "collaboration_modes_enabled";
    "initial_collaboration_mask"; "active_mode_kind"; "effective_reasoning_effort";
    "effective_collaboration_mode"; "refresh_model_display"; "refresh_model_dependent_surfaces";
    "apply_thread_settings"; "set_effective_collaboration_mode"; "model_display_name";
    "model_display_name_for"; "collaboration_mode_label"; "collaboration_mode_indicator";
    "update_collaboration_mode_indicator"; "refresh_goal_status_indicator_for_time_tick"; "goal_status_indicator";
    "on_thread_goal_updated"; "cycle_collaboration_mode"; "set_collaboration_mask_from_user_action";
    "set_collaboration_mask"; "submit_collaboration_mode_settings_update";
  ]
  let match_arms_in_order = [
    "Some(true)";
    "Some(false)";
    "None";
    "Ok(profile)";
    "Err(err)";
    "ModeKind::Plan";
    "ModeKind::Default";
    "None | Some(ReasoningEffortConfig::None)";
    "Some(effort)";
  ]
  let app_events_in_order = [
    "SettingsSelectionClosed"; "DisableUnavailableDaybreak"; "RefreshWindowsSandbox";
    "SubmitThreadOp";
  ]
  let wording = [
    "Daybreak is required for this model";
    "Disable broader access for cybersecurity work";
    "Enable broader access for cybersecurity work";
    "Learn about broader access for cybersecurity work";
    "Manage broader access for cybersecurity work";
    "failed to set approval_policy on chat config";
    "failed to update constrained chat widget feature state";
    "Model {} does not support image inputs. Remove images or switch models.";
    "ignoring app-server ThreadSettingsUpdated with invalid thread_id";
    "Invalid cwd in thread settings";
    "Invalid sandbox policy in thread settings";
    "failed to sync approval_policy from ThreadSettingsUpdated";
    "failed to sync permissions from ThreadSettingsUpdated";
    "failed to replace permissions from ThreadSettingsUpdated after constraint fallback";
    "Model changed to {next_model}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/rate_limits.rs (871 upstream lines) ---- *)
(* Rate-limit warning, prompt, and notice surfaces, plus quota-aware  *)
(* account refresh cadence. *)
module Chatwidget_rate_limits = struct
  let upstream_lines = 871
  let constants = [
    ("WORKSPACE_NUDGE_VIEW_ID", "\"workspace-usage-nudge\"");
    ("NUDGE_MODEL_SLUG", "crate::model_catalog::LUNA_MODEL");
    ("RATE_LIMIT_SWITCH_PROMPT_THRESHOLD", "90");
    ("RATE_LIMIT_SWITCH_PROMPT_VIEW_ID", "\"rate-limit-switch-prompt\"");
    ("PRIMARY_LIMIT_FALLBACK_LABEL", "\"usage\"");
    ("SECONDARY_LIMIT_FALLBACK_LABEL", "\"secondary usage\"");
    ("MINUTES_PER_HOUR", "60");
    ("MINUTES_PER_5_HOURS", "5 * MINUTES_PER_HOUR");
    ("MINUTES_PER_DAY", "24 * MINUTES_PER_HOUR");
    ("MINUTES_PER_WEEK", "7 * MINUTES_PER_DAY");
    ("MINUTES_PER_MONTH", "30 * MINUTES_PER_DAY");
    ("MINUTES_PER_YEAR", "365 * MINUTES_PER_DAY");
  ]
  let enums = [
    ("RateLimitSwitchPromptState", [
       "Idle"; "Pending"; "Shown"; "Recovering";
     ]);
    ("RateLimitErrorKind", [
       "ServerOverloaded"; "UsageLimit"; "Generic";
     ]);
    ("RateLimitSnapshotSource", [
       "AccountUsage"; "RollingUpdate"; "ProviderTurn"; "ProviderUsage";
     ]);
  ]
  let structs = [
    ("PendingCreditsNudge", [
       "request_id: Uuid"; "credit_type: AddCreditsNudgeCreditType";
     ]);
    ("RateLimitWarningState", [
       "secondary_index: usize"; "primary_index: usize";
     ]);
  ]
  let functions_in_order = [
    "take_warnings"; "limit_label_for_window"; "get_limits_duration";
    "fallback_limit_label"; "is_approximate_window"; "app_server_rate_limit_error_kind";
    "is_app_server_cyber_policy_error"; "has_usable_workspace_credits"; "quota_provider_id";
    "forget_inherited_quota_provider"; "quota_source"; "rate_limit_source";
    "provider_usage_changed"; "rate_limit_refresh_interval"; "hold_rate_limit_recovery";
    "finish_rate_limit_recovery"; "on_rate_limit_snapshot"; "observe_quota_plan";
    "on_rolling_rate_limit_snapshot"; "on_rate_limit_snapshot_from"; "on_provider_usage_read";
    "cache_rate_limit_snapshot"; "lower_cost_preset"; "rate_limit_switch_prompt_hidden";
    "maybe_show_pending_rate_limit_prompt"; "tick_rate_limit_recovery_prompt"; "open_rate_limit_switch_prompt";
    "open_workspace_owner_nudge_prompt"; "start_add_credits_nudge_email_request"; "finish_add_credits_nudge_email_request";
    "set_rate_limit_switch_prompt_hidden";
  ]
  let match_arms_in_order = [
    "| AppServerCodexErrorInfo::PolicyCapacityUnavailable";
    "| AppServerCodexErrorInfo::OrganizationSpendLimitExceeded";
    "RateLimitSource::Account";
    "RateLimitSource::Provider { thread_id, .. }";
    "RateLimitSwitchPromptState::Pending";
    "RateLimitSwitchPromptState::Shown if replenished";
    "RateLimitSwitchPromptState::Shown";
    "| RateLimitSwitchPromptState::Recovering { .. }";
    "AddCreditsNudgeCreditType::Credits";
    "AddCreditsNudgeCreditType::UsageLimit";
    "(AddCreditsNudgeCreditType::Credits, Err(_))";
    "(AddCreditsNudgeCreditType::UsageLimit, Err(_))";
  ]
  let app_events_in_order = [
    "CodexOp"; "UpdateModel"; "UpdateReasoningEffort";
    "UpdateRateLimitSwitchPromptHidden"; "PersistRateLimitSwitchPromptHidden"; "SendAddCreditsNudgeEmail";
  ]
  let key_codes_in_order = [
    "Char";
  ]
  let wording = [
    "secondary usage";
    "Heads up, you have less than {remaining_percent:.0}% of your {limit_label} limit left.";
    "Run /status for a breakdown.";
    "You’re no longer close to your usage limit.";
    "Dismissing in {seconds} {unit}…";
    "Dismiss";
    "Uses fewer credits for upcoming turns";
    "Switch to {switch_model}";
    "Keep current model";
    "Keep current model (never show again)";
    "Hide future rate limit reminders about switching models";
    "Approaching rate limits";
    "Switch to {switch_model} for lower credit usage?";
    "You've reached your workspace credit limit";
    "Your workspace is out of credits. Ask your workspace owner to add more. Notify owner?";
    "Usage limit reached";
    "Request a limit increase from your owner to continue using codex. Request increase?";
    "Yes";
    "No (default)";
    "Workspace owner notified.";
    "Workspace owner was already notified recently.";
    "Could not notify your workspace owner. Please try again.";
    "Limit increase requested.";
    "A limit increase was already requested recently.";
    "Could not request a limit increase. Please try again.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/model_popups.rs (820 upstream lines) ---- *)
(* Model, collaboration, and reasoning popups for `ChatWidget`.  Thes *)
(* e surfaces are tightly related because changing one often redirect *)
(* s into another, especially while Plan mode is active. *)
module Chatwidget_model_popups = struct
  let upstream_lines = 820
  let constants = [
    ("ULTRA_REASONING_CONCURRENCY_WARNING_THRESHOLD", "8");
    ("MODEL_OPTIONS_VIEW_ID", "\"model-options\"");
    ("MODEL_LOADING_VIEW_ID", "\"model-loading\"");
    ("MODEL_SELECTION_VIEW_ID", "\"model-selection\"");
    ("ALL_MODELS_SELECTION_VIEW_ID", "\"all-models-selection\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "open_model_popup"; "model_menu_header"; "model_picker_header";
    "model_menu_warning_line"; "custom_openai_base_url"; "custom_inference_endpoint";
    "open_model_popup_with_presets"; "is_auto_model"; "auto_model_order";
    "open_all_models_popup"; "open_all_models_popup_with_view_id"; "model_selection_actions";
    "should_prompt_plan_mode_reasoning_scope"; "open_plan_reasoning_scope_prompt"; "open_reasoning_popup";
    "open_advanced_reasoning_popup"; "is_advanced_reasoning_effort"; "reasoning_effort_label";
    "reasoning_effort_sentence_label"; "ultra_reasoning_concurrency_warning";
  ]
  let match_arms_in_order = [
    "Ok(models)";
    "Err(_)";
    "\"codex-auto-fast\"";
    "\"codex-auto-balanced\"";
    "\"codex-auto-thorough\"";
    "[option]";
    "Some(ReasoningEffortConfig::None)";
    "Some(selected_effort)";
    "None";
    "Some(plan_effort)";
    "ReasoningEffortConfig::Max";
    "ReasoningEffortConfig::Ultra";
    "ReasoningEffortConfig::None";
    "ReasoningEffortConfig::Minimal";
    "ReasoningEffortConfig::Low";
    "ReasoningEffortConfig::Medium";
    "ReasoningEffortConfig::High";
    "ReasoningEffortConfig::XHigh";
    "ReasoningEffortConfig::Persistent";
    "ReasoningEffortConfig::Custom(value)";
    "effort";
  ]
  let app_events_in_order = [
    "FetchModels"; "OpenReasoningPopup"; "OpenAllModelsPopup";
    "UpdateLunaReserveReasoning"; "OpenPlanReasoningScopePrompt"; "InsertHistoryCell";
    "UpdatePlanModeReasoningEffort"; "PersistPlanModeReasoningEffort"; "UpdateReasoningEffort";
    "PersistModelSelection"; "OpenAdvancedReasoningPopup";
  ]
  let wording = [
    "Model selection is disabled until startup completes.";
    "Models are being updated; please try /model again in a moment.";
    "Loading models…";
    "server effort";
    "Accepted for future turns: {} · {effort}";
    "Showing the server’s default models.";
    "Changes apply only to this session.";
    "Warning: OpenAI base URL is overridden to {base_url}. Selecting models may not be supported or work properly.";
    "To update, see /daemon.";
    "Older server v{server} may list fewer models than CLI v{client}.{guidance}";
    "All models";
    "Choose a specific model and reasoning level (current: {current_label})";
    "Select Model";
    "Pick a quick auto mode or browse all models.";
    "No additional models are available right now.";
    "Select Model and Effort";
    "no reasoning";
    "the selected reasoning";
    "Always use {reasoning_phrase} in Plan mode";
    "user-chosen Plan override ({})";
    "built-in Plan default ({})";
    "built-in Plan default (no reasoning)";
    "built-in Plan default";
    "Set the global default reasoning level and Plan mode override, replacing the current {plan_reasoning_source}";
    "Choose where to apply {reasoning_phrase}.";
    "⚠ {effort_label} reasoning effort can quickly consume Plus plan rate limits";
    "(default)";
    "More reasoning…";
    "{advanced_label} {verb} usage limits faster";
    "Select Reasoning Level for {model_label}";
    "For difficult problems when quality matters more than speed · higher usage";
    "For demanding work using multiple agents · highest usage";
    "advanced choices are limited to Max and Ultra";
    "Advanced Reasoning";
    "⚠ Consumes usage limits faster";
    "None";
    "Minimal";
    "Low";
    "Medium";
    "High";
    "Extra high";
    "Max";
    "Ultra";
    "Persistent";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/input_submission.rs (764 upstream lines) ---- *)
(* User-message and shell-prompt submission behavior for `ChatWidget` *)
(* . *)
module Chatwidget_input_submission = struct
  let upstream_lines = 764
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_task_mentions_enabled"; "task_mentions_enabled"; "can_mention_cloud_from_local";
    "on_cloud_tasks_available"; "on_task_search_result"; "user_message_from_submission";
    "submit_shell_command"; "reject_user_shell_command"; "submit_shell_command_with_history";
    "submit_queued_shell_prompt"; "submit_user_message"; "submit_prompt";
    "submit_user_message_with_shell_escape_policy"; "prepare_safety_recourse_rewrite"; "submit_user_message_with_history_and_shell_escape_policy";
    "submit_user_message_with_prepared_images"; "restore_blocked_image_submission";
  ]
  let match_arms_in_order = [
    "Some(command)";
    "None";
    "ShellEscapePolicy::Allow";
    "ShellEscapePolicy::Disallow";
    "crate::ThreadParamsMode::Cloud";
    "crate::ThreadParamsMode::Remote";
    "crate::ThreadParamsMode::Embedded";
    "QueueDrain::Continue";
    "QueueDrain::Stop";
    "UserMessageSource::DirectEnter";
    "UserMessageSource::StartupPrompt";
    "UserMessageSource::Prompt | UserMessageSource::InlinePlan";
    "UserMessageSource::QuestionAnswer";
    "UserMessageSource::SafetyRecourse";
    "Some(text)";
  ]
  let app_events_in_order = [
    "InsertHistoryCell";
  ]
  let wording = [
    "cannot submit user message before session is configured; queueing";
    "Remove the Cloud skill or send this prompt in Cloud.";
    "Thread model is unavailable. Wait for the thread to finish syncing or choose a model before sending input.";
    "Input exceeds the maximum length of {MAX_USER_INPUT_TEXT_CHARS} characters.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/rendering.rs (719 upstream lines) ---- *)
(* Shared composer and live-history composition for inline and owned  *)
(* transcript surfaces. *)
module Chatwidget_rendering = struct
  let upstream_lines = 719
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("BlockedThreadNotice", [
       "widget: &'a ChatWidget"; "view: BlockedThreadView<'a>";
     ]);
    ("TranscriptAreaRenderable", [
       "bidi_layout: bool"; "child: &'a dyn HistoryCell"; "top: u16"; "right: u16";
       "persistent_layout: Option<PersistentActiveCellLayout<'a>>";
     ]);
    ("PersistentActiveCellLayout", [
       "cache: &'a Cell<Option<ActiveCellLayoutCache>>"; "cell_identity: usize"; "revision: u64"; "render_mode: HistoryRenderMode";
     ]);
  ]
  let functions_in_order = [
    "render"; "desired_height"; "card_lines";
    "read_only_card_lines"; "can_continue"; "footer_lines";
    "link_preview_area"; "prepare_composer_images"; "as_renderable";
    "as_renderable_with_options"; "centered_dialog"; "park_approval_cursor";
    "as_backdrop_renderable"; "bottom_pane_renderable"; "composer_pane_renderable";
    "active_cell_display_hyperlink_lines"; "live_auxiliary_cells"; "active_cell_hyperlink_lines_with";
    "begin_steer_hint_draw"; "finish_steer_hint_draw"; "note_rendered_width";
    "layout"; "child_area"; "cursor_pos";
    "cursor_style";
  ]
  let match_arms_in_order = [
    "BlockedThreadView::ProviderError(error)";
    "BlockedThreadView::ReadOnly(reason)";
    "ReadOnlyThread::ExternalWriter";
    "ReadOnlyThread::Unarchived";
    "ReadOnlyThread::Archived";
    "BlockedThreadView::ProviderError(_)";
    "BlockedThreadView::ReadOnly(_)";
    "Some(dialog)";
    "None";
    "Some(_)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc"; "Char";
  ]
  let wording = [
    "Continue in a new chat";
    "Configuration on {}";
    "This conversation is open in another app";
    "This thread was unarchived";
    "This thread was archived";
    "continue in new chat";
    "start fresh";
    "command center";
    "other chats";
    "your Dot";
    "{glyph} Summoning {name}…";
    "Esc to cancel";
    "Forking conversation…";
    "Cloud";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/turn_runtime.rs (680 upstream lines) ---- *)
(* Agent turn lifecycle and runtime bookkeeping for `ChatWidget`.  Th *)
(* is module owns task start/completion state, runtime metrics, plan  *)
(* updates, and completion metadata rendering. Terminal errors retire *)
(*  unfinished questions independently of queued input delivery. *)
module Chatwidget_turn_runtime = struct
  let upstream_lines = 680
  let constants = [
    ("LEGACY_SAFETY_ACCESS_BLOCK_PREFIX", "\"Invalid prompt: we've limited access to this content for safety reasons.\"");
    ("BIO_POLICY_SAFETY_ACCESS_BLOCK_PREFIX", "\"This content was flagged for possible biological risk.\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "is_bio_policy_error"; "is_safety_access_block_message"; "clear_guardian_review_status";
    "finish_closed_turn"; "update_task_running_state"; "collect_runtime_metrics_delta";
    "apply_runtime_metrics_delta"; "log_websocket_timing_totals"; "refresh_runtime_metrics";
    "on_task_started"; "on_replayed_task_started"; "on_task_complete";
    "can_notify_turn_complete"; "finish_cloud_handoff"; "maybe_prompt_plan_implementation";
    "open_plan_implementation_prompt"; "plan_implementation_context_usage_label"; "has_unsent_input";
    "has_queued_follow_up_messages"; "handle_app_server_steer_rejected_error"; "finalize_turn";
    "clear_turn_command_state"; "on_server_overloaded_error"; "on_error";
    "handle_turn_start_rejection"; "cyber_policy_notice"; "daybreak_refusal_action";
    "on_cyber_policy_error"; "on_rate_limit_error"; "handle_non_retry_error";
    "on_warning"; "on_app_server_model_verification"; "on_plan_update";
  ]
  let match_arms_in_order = [
    "Notice::Disabled";
    "Notice::SwitchModel(model)";
    "Notice::Apply | Notice::Astra | Notice::Enabled";
    "RateLimitReachedType::WorkspaceOwnerCreditsDepleted";
    "RateLimitReachedType::WorkspaceMemberCreditsDepleted";
    "other";
    "Some(RateLimitReachedType::WorkspaceOwnerCreditsDepleted)";
    "Some(RateLimitReachedType::WorkspaceOwnerUsageLimitReached)";
    "Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted)";
    "Some(RateLimitReachedType::WorkspaceMemberUsageLimitReached)";
    "Some(RateLimitReachedType::RateLimitReached) | None";
    "RateLimitErrorKind::ServerOverloaded";
    "RateLimitErrorKind::UsageLimit | RateLimitErrorKind::Generic";
    "StepStatus::Completed";
    "StepStatus::Pending | StepStatus::InProgress";
  ]
  let app_events_in_order = [
    "PersistDaybreakSelection"; "SwitchToDaybreakModel"; "RefreshRateLimits";
  ]
  let wording = [
    "Invalid prompt: we've limited access to this content for safety reasons.";
    "This content was flagged for possible biological risk.";
    "This request has been flagged for possible biological risk.";
    "Working";
    "WebSocket timing: {label}";
    "Codex is currently experiencing high load.";
    "Enable Daybreak";
    "Switch to {name} and enable Daybreak";
    "Turn on Daybreak for your next request?";
    "Not now";
    "You're out of credits. Your workspace is out of credits. Add credits to continue using Codex.";
    "Usage limit reached. You've reached your usage limit. Increase your limits to continue using codex.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/quick_dials.rs (647 upstream lines) ---- *)
(* Numbered reusable inputs with one HUD and pickers for editing, sav *)
(* ing, and deleting. Saving leaves the draft untouched; recall prese *)
(* rves drafts and obeys normal command gates. The shared-leader subm *)
(* enu respects popup ownership, cancellation, and held-key repeats. *)
module Chatwidget_quick_dials = struct
  let upstream_lines = 647
  let constants : (string * string) list = []
  let enums = [
    ("QuickDialPickerMode", [
       "Save"; "Edit"; "Clear";
     ]);
    ("QuickDialEditorTarget", [
       "PickSlot"; "Slot";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "render"; "desired_height"; "quick_dial_label";
    "quick_dial_menu_open"; "quick_dial_hud"; "composer_quick_dial_text";
    "current_model_quick_dial"; "current_terminal_title_quick_dial"; "current_status_line_quick_dial";
    "quick_dials_available"; "recall_quick_dial"; "open_quick_dials_picker";
    "open_quick_dial_save_picker"; "show_quick_dials_picker"; "open_quick_dial_editor";
    "open_quick_dial_prefills"; "confirm_quick_dial"; "cancel_quick_dial_menu";
    "open_quick_dial_menu"; "handle_quick_dial_menu"; "status_surface_quick_dial";
  ]
  let match_arms_in_order = [
    "QuickDialPickerMode::Save";
    "QuickDialPickerMode::Edit | QuickDialPickerMode::Clear";
    "QuickDialPickerMode::Save if has_saved";
    "QuickDialPickerMode::Edit";
    "QuickDialPickerMode::Clear";
    "QuickDialEditorTarget::PickSlot";
    "QuickDialEditorTarget::Slot(slot)";
    "AskForApproval::UnlessTrusted";
    "AskForApproval::OnRequest";
    "AskForApproval::Never";
    "Ok(dial)";
    "Err(reason)";
    "(Some(old), Some(new))";
    "(Some(old), None)";
    "(None, Some(new))";
    "(None, None)";
    "KeyCode::Esc";
    "KeyCode::Char('n')";
    "KeyCode::Char('s')";
    "KeyCode::Char('e')";
    "KeyCode::Char('d')";
  ]
  let app_events_in_order = [
    "FollowTranscript"; "ConfirmQuickDial"; "SaveQuickDial";
    "OpenQuickDialEditor"; "OpenQuickDialSavePicker"; "RecallQuickDial";
  ]
  let key_codes_in_order = [
    "Char"; "Enter"; "Esc";
  ]
  let wording = [
    "No presets saved. Press n to create one.";
    "from settings";
    "Presets";
    "Images cannot be copied into a preset. Starting with empty text.";
    "Linked mentions cannot be copied into a preset. Starting with empty text.";
    "The current model cannot be recalled with /model.";
    "/model {}";
    "Choose an available reasoning effort with /model before saving.";
    "Choose an available speed with /model before saving.";
    "Choose available terminal-title items with /title before saving.";
    "Choose available status-line items with /statusline before saving.";
    "Presets are unavailable in this conversation.";
    "Presets are available after startup completes.";
    "Preset {slot}: {reason}";
    "Preset {slot} was not sent. Use /goal to enable persistent mode, then send the task.";
    "Save preset to slot";
    "Edit a preset";
    "Delete a preset";
    "New preset";
    "Edit preset {slot}";
    "review changes";
    "choose slot";
    "Write a prompt or slash command";
    "The approval policy cannot be recalled.";
    "The permission profile name cannot be recalled.";
    "/permissions {profile_id} --approval-policy={approval_policy} --reviewer={}";
    "Select a named permission profile with /permissions first.";
    "Current model";
    "Current permissions";
    "Current terminal title";
    "Current status line";
    "Start preset from current settings";
    "Replace";
    "Delete";
    "Save";
    "{action} preset {slot}?";
    "{action} preset {slot}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/usage.rs (639 upstream lines) ---- *)
module Chatwidget_usage = struct
  let upstream_lines = 639
  let constants = [
    ("USAGE_MENU_VIEW_ID", "\"usage-menu\"");
    ("RATE_LIMIT_RESET_VIEW_ID", "\"rate-limit-reset\"");
    ("RATE_LIMIT_RESET_CONFIRMATION_VIEW_ID", "\"rate-limit-reset-confirmation\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "usage_command_available"; "usage_menu_supports_resets"; "sync_usage_command_enabled";
    "open_usage_menu"; "usage_menu_params"; "finish_usage_menu_rate_limit_refresh";
    "show_rate_limit_reset_loading_popup"; "finish_rate_limit_reset_credits_refresh"; "rate_limit_reset_picker_params";
    "show_rate_limit_reset_confirmation"; "start_rate_limit_reset_consumption"; "rate_limit_reset_message_params";
    "reset_refresh_params"; "show_rate_limit_reset_consuming_popup"; "finish_rate_limit_reset_consume";
    "finish_post_consume_reset_credits_refresh"; "rate_limit_reset_success_loading_params"; "replace_rate_limit_reset_popup";
    "start_rate_limit_reset_startup_check"; "finish_rate_limit_reset_hint_refresh"; "clear_pending_rate_limit_reset_requests";
    "clear_pending_rate_limit_reset_hint"; "pending_rate_limit_reset_hint"; "take_pending_rate_limit_reset_hint";
    "set_rate_limit_reset_available_hint"; "take_next_rate_limit_reset_request_id"; "usage_hint_line";
    "reset_label";
  ]
  let match_arms_in_order = [
    "None";
    "Some(_)";
    "Ok(response)";
    "Err(_)";
    "ConsumeAccountRateLimitResetCreditOutcome::NothingToReset";
    "ConsumeAccountRateLimitResetCreditOutcome::NoCredit";
    "| ConsumeAccountRateLimitResetCreditOutcome::AlreadyRedeemed";
  ]
  let app_events_in_order = [
    "RefreshRateLimits"; "OpenAnalytics"; "OpenRateLimitResetCredits";
    "OpenRateLimitResetConfirmation"; "ConsumeRateLimitResetCredit";
  ]
  let wording = [
    "Account usage and resets.";
    "ChatGPT account analytics. Use /status for gateway spend.";
    "Usage";
    "Usage history";
    "Requires a local app server";
    "View analytics";
    "Check availability";
    "None available";
    "Redeem reset";
    "Usage limit resets";
    "Checking your available resets...";
    "Loading...";
    "You don't have any usage limit resets available.";
    "Couldn't load usage limit resets. Please try again.";
    "Cancel";
    "Use this reset?";
    "Yes, use reset";
    "No, go back";
    "Choose a different reset";
    "Close";
    "Try again";
    "Resetting your usage...";
    "Using a reset...";
    "Your usage does not need a reset right now.";
    "That reset is no longer available. Refresh to see your current resets.";
    "No usage limit resets are available.";
    "Couldn't reset usage. Please try again.";
    "Usage reset. You have {available_count} {} left.";
    "Usage reset.";
    "Usage reset. Checking your remaining resets...";
    "Refreshing...";
    "You have {available_count} {} available. Run /usage to use one.";
    "usage limit reset";
    "usage limit resets";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/input_flow.rs (625 upstream lines) ---- *)
(* User input submission, queue draining, and draft restore flow for  *)
(* `ChatWidget`.  The queue data itself lives in `input_queue`; this  *)
(* module owns the app-level effects around taking composer input, su *)
(* bmitting user turns, draining queued follow-ups, and restoring dra *)
(* ft state across interrupts or thread *)
module Chatwidget_input_flow = struct
  let upstream_lines = 625
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_parent_owned_thread"; "cloud_input_waiting"; "handle_composer_input_result";
    "defer_input_until_settings_applied"; "on_modal_or_popup_closed"; "resume_queue_after_dispatch";
    "queue_user_message"; "set_queue_submissions_until_session_configured"; "queue_user_message_with_options";
    "queue_user_message_with_options_and_source"; "maybe_send_next_queued_input"; "is_user_turn_pending_or_running";
    "only_user_shell_commands_running"; "refresh_pending_input_preview"; "submit_user_message_with_mode";
    "queued_user_message_texts";
  ]
  let match_arms_in_order = [
    "InputResult::None";
    "| InputResult::CommandWithArgs(..)";
    "| InputResult::None";
    "InputResult::Command(cmd)";
    "InputResult::ServiceTierCommand(command)";
    "InputResult::CommandWithArgs(cmd, args, text_elements)";
    "InputResult::ParentOwnedInputBlocked";
    "UserMessageSource::DirectEnter";
    "source";
    "QueuedInputAction::Plain";
    "QueuedInputAction::Literal";
    "QueuedInputAction::ParseSlash | QueuedInputAction::PersistentCommand";
    "QueuedInputAction::RunShell";
  ]
  let app_events_in_order = [
    "FollowTranscript"; "Dot"; "SettingsSelectionClosed";
    "ResumeQueuedInput";
  ]
  let wording = [
    "Return to your coding thread to use this command.";
    "Attach this image from a local file to send it to your Dot.";
    "Send up to 10 images in one Dot message.";
    "Working";
    "only a startup user turn waits for an attachment";
    "Preparing images: {}";
    "Cannot switch collaboration mode while a turn is running.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/session_flow.rs (550 upstream lines) ---- *)
(* Session configuration and thread-header orchestration for `ChatWid *)
(* get`. Confirmed model-picker changes can offer the flourish only o *)
(* n their original task; the app checks the previous model when it a *)
(* pplies the final selection. *)
module Chatwidget_session_flow = struct
  let upstream_lines = 550
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "has_persistable_activity"; "has_retainable_thread"; "schedule_backend_banner_fallback";
    "accept_startup_approval_policy"; "mark_fresh_task"; "set_sparkle_terminal_focus";
    "prepare_composer_sparkle_key"; "sparkle_thread_for_picker_action"; "on_sparkle_model_selected_from_picker";
    "custom_statusline_enabled"; "on_session_configured_with_display_and_fork_parent_title"; "handle_thread_session";
    "handle_thread_session_quiet"; "handle_side_thread_session"; "emit_forked_thread_event";
    "reset_after_prompt_revert"; "emit_prompt_edit_thread_event"; "display_thread_name";
    "on_thread_name_updated"; "set_skills";
  ]
  let match_arms_in_order = [
    "Some(collaboration_mode)";
    "None";
    "ThreadItemPayload::AgentMessage { text, .. }";
    "ThreadItemPayload::Plan { text, .. }";
  ]
  let app_events_in_order = [
    "ApplyBackendBannerFallback"; "RefreshWindowsSandbox"; "Provider";
    "InsertHistoryCell";
  ]
  let wording = [
    "failed to sync approval_policy from SessionConfigured";
    "failed to sync permissions from SessionConfigured";
    "failed to replace permissions from SessionConfigured after constraint fallback";
    "Daybreak is on for new turns.";
    "Thread forked from";
    "Conversation reverted to this point. File changes are unchanged.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/reconnect.rs (545 upstream lines) ---- *)
(* Disconnects preserve input and reconcile confirmed submissions bef *)
(* ore resuming unsent queues. Unavailable threads retain uncertain p *)
(* rompts in recovered queues before clearing activity. *)
module Chatwidget_reconnect = struct
  let upstream_lines = 545
  let constants = [
    ("RECONNECT_VIEW_ID", "\"reconnect\"");
    ("RECONNECT_DISCARD_VIEW_ID", "\"reconnect-discard\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "begin_cloud_connection"; "finish_cloud_connection"; "archive_cloud_connection";
    "cloud_input_turn"; "cloud_connection_pending"; "block_recovered_recall";
    "protects_cloud_draft"; "fail_cloud_connection"; "record_realtime_disconnect_failure";
    "pause_for_disconnect"; "pause_for_rejected_startup"; "pause_for_disconnect_inner";
    "accepts_reconnect_shortcut"; "show_reconnecting"; "set_disconnected_footer";
    "restore_reconnected_input"; "warn_unconfirmed_input"; "reconcile_cloud_input";
    "reconcile_recovered_messages"; "pause_unavailable_thread"; "handle_disconnected_view_key";
    "active_view_accepts_input_when_disconnected"; "cancel_active_disconnected_view"; "active_view_is";
    "composer_paste_deadline"; "cancel_cloud_handoff_input"; "set_composer_restricted_input_mode";
    "handle_restricted_key"; "reconnect_failed";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order = [
    "RetryReconnect"; "ExitFromReconnect";
  ]
  let key_codes_in_order = [
    "Char"; "Null";
  ]
  let wording = [
    "Connecting to Cloud…";
    "Save or clear your draft before editing a recovered message.";
    "Cloud conversation did not open";
    "draft kept";
    "Reconnecting to server…";
    "reconnect in Insert mode";
    "message with attachments";
    "Couldn't confirm whether “{preview}” was sent. It hasn't been resent.";
    "Couldn't reconnect to the app server";
    "Check that the server is running. Copy unsent work before exiting.";
    "Try again";
    "Exit";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/command_lifecycle.rs (539 upstream lines) ---- *)
(* Command execution lifecycle handlers for `ChatWidget`.  This modul *)
(* e owns command start/output/completion rendering, including active *)
(*  exec-cell grouping and unified exec wait state. *)
module Chatwidget_command_lifecycle = struct
  let upstream_lines = 539
  let constants : (string * string) list = []
  let enums = [
    ("ExecEndTarget", [
       "ActiveTracked"; "OrphanHistoryWhileActiveExec"; "NewCell";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "flush_unified_exec_wait_streak"; "on_command_execution_started"; "on_exec_command_output_delta";
    "on_terminal_interaction"; "on_command_execution_completed"; "track_unified_exec_process_begin";
    "clear_background_terminals"; "begin_background_terminal_restore"; "restore_background_terminals";
    "track_unified_exec_process_end"; "sync_unified_exec_footer"; "track_unified_exec_output_chunk";
    "handle_command_execution_started_now"; "handle_command_execution_completed_now";
  ]
  let match_arms_in_order = [
    "Some(_)";
    "None";
    "Some(rc)";
    "Some(cell)";
    "Some(exec_cell) if exec_cell.is_active()";
    ".is_some_and(history_cell::ComputerActivityCell::is_active)";
    "Some(_) | None";
    "ExecEndTarget::ActiveTracked";
    "ExecEndTarget::OrphanHistoryWhileActiveExec | ExecEndTarget::NewCell";
  ]
  let app_events_in_order = [
    "InsertHistoryCell"; "CompleteBackgroundCommand";
  ]
  let wording = [
    "Waiting for background terminal";
    "active exec cell should contain {id}";
    "new exec cell should contain {id}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/backend_banners.rs (535 upstream lines) ---- *)
(* Account banners and response-driven model transitions for the sele *)
(* cted task.  Only explicitly dismissible, previously shown occurren *)
(* ces can be dismissed. Model changes hide content without dismissin *)
(* g it; an authoritative replacement/absence starts a new occurrence *)
(* . Reserve recovery uses a focused pi *)
module Chatwidget_backend_banners = struct
  let upstream_lines = 535
  let constants : (string * string) list = []
  let enums = [
    ("AutomaticModelSwitchReason", [
       "UsageLimit"; "UsageRecovered";
     ]);
  ]
  let structs = [
    ("AutomaticModelSwitch", [
       "model: ModelPreset"; "effort: Option<ReasoningEffort>"; "reason: AutomaticModelSwitchReason";
     ]);
    ("AutomaticModelSwitchState", [
       "reserve_return: Option<ReserveReturnModel>"; "replaced_model: Option<String>";
     ]);
    ("BackendBannerState", [
       "account_id: Option<String>"; "ordinary_usage_recovered: bool"; "banner: Option<BackendBanner>"; "presented: Option<BackendBanner>";
       "shown: bool"; "dismissed: bool"; "picker_dismissed: Arc<AtomicBool>";
     ]);
  ]
  let functions_in_order = [
    "restrict_model_picker_to_luna_reserve"; "invalidate_ordinary_usage_recovery"; "waiting_for_luna_reserve";
    "backend_banner_fallback"; "prepare_luna_reserve_return"; "clear_reserve_return";
    "show_unavailable_reserve_recovery"; "defer_pending_turn_for_luna_reserve"; "finish_backend_banner_fallback";
    "apply_reserve_fallback_to_pending_turn"; "inherit_backend_banner_state"; "update_backend_banner";
    "reserve_notice_already_shown"; "observe_backend_banner_view"; "refresh_backend_banner_visibility";
    "sync_backend_banner_view"; "dismiss_backend_banner_for_new_turn"; "has_applicable_backend_banner";
    "clear_backend_banner";
  ]
  let match_arms_in_order = [
    "Some(_) | None";
    "(true, Some(content))";
    "(_, content)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Usage limit reached";
    "Your included usage is exhausted. Choose an option below to continue.";
    "Continue with Luna Reserve";
    "to confirm";
    "to continue working";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/skills.rs (526 upstream lines) ---- *)
module Chatwidget_skills = struct
  let upstream_lines = 526
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("ToolMentions", [
       "names: HashSet<String>"; "linked_paths: HashMap<String, String>";
     ]);
  ]
  let functions_in_order = [
    "set_cloud_account_skills"; "open_skills_list"; "open_skills_menu";
    "open_manage_skills_popup"; "update_skill_enabled"; "handle_manage_skills_closed";
    "set_skills_from_response"; "annotate_skill_reads_in_parsed_cmd"; "enabled_skills_for_mentions";
    "collect_tool_mentions"; "contains_tool_mention"; "find_skill_mentions_with_tool_mentions";
    "find_app_mentions"; "is_app_mentionable"; "extract_tool_mentions_from_text";
    "extract_tool_mentions_from_text_with_sigil"; "is_skill_path"; "normalize_skill_path";
    "app_id_from_path";
  ]
  let match_arms_in_order = [
    "(0, _)";
    "(_, 0)";
  ]
  let app_events_in_order = [
    "OpenSkillsList"; "OpenManageSkillsPopup";
  ]
  let wording = [
    "List skills";
    "Tip: press $ to open this list directly";
    "Enable/Disable Skills";
    "Enable or disable skills";
    "Skills";
    "Choose an action";
    "No skills available.";
    "skill has no absolute path for configuration";
    "Disabled {disabled_count} skill{disabled_suffix}";
    "Enabled {enabled_count} skill{enabled_suffix}";
    "Enabled {enabled_count} skill{enabled_suffix}, disabled {disabled_count} skill{disabled_suffix}";
    "SKILL.md";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/permission_popups.rs (518 upstream lines) ---- *)
(* Permission and approval popup flows for `ChatWidget`.  This module *)
(*  presents permission choices and confirmations in the shared picke *)
(* r; Windows-specific sandbox prompting lives beside it in `windows_ *)
(* sandbox_prompts`. *)
module Chatwidget_permission_popups = struct
  let upstream_lines = 518
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "open_approvals_popup"; "open_permissions_popup"; "open_legacy_permissions_popup";
    "open_auto_review_denials_popup"; "approve_recent_auto_review_denial"; "approval_preset_actions";
    "permission_profile_selection_actions"; "permission_mode_actions"; "preset_matches_current";
    "open_full_access_confirmation";
  ]
  let match_arms_in_order = [
    "Ok(())";
    "Err(err)";
    "\"full-access\"";
    "\"read-only\"";
    "\"auto\"";
  ]
  let app_events_in_order = [
    "ApproveRecentAutoReviewDenial"; "SubmitThreadOp"; "CodexOp";
    "UpdateAskForApprovalPolicy"; "UpdateActivePermissionProfile"; "UpdateApprovalsReviewer";
    "InsertHistoryCell"; "SelectPermissionProfile"; "OpenWindowsSandboxEnablePrompt";
    "OpenFullAccessConfirmation"; "OpenPermissionsPopup"; "OpenApprovalsPopup";
  ]
  let wording = [
    "{ASK_FOR_APPROVAL_LABEL} (non-admin sandbox)";
    "Update Model Permissions";
    "No recent auto-review denials in this thread.";
    "Denials are recorded after auto-review rejects an action.";
    "That thread is no longer available.";
    "Action";
    "Rationale";
    "Auto-review did not include a rationale";
    "Auto-review Denials";
    "Select a denied action to approve.";
    "That auto-review denial is no longer available.";
    "Approval recorded for one retry of the selected auto-review denial.";
    "The model will see the approval context; the retry still goes through auto-review.";
    "Permissions updated to {label}";
    "Enable full access?";
    "We strongly recommend selecting \"Ask for approval\" instead.";
    "Cyber models carry a higher risk of dangerous actions.";
    "Ensure proper safeguards are in place before granting full access.";
    "Yes, continue anyway";
    "Apply full access for this session";
    "Cancel";
    "Go back without enabling full access";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/connectors.rs (514 upstream lines) ---- *)
(* Connector cache, popup, and refresh handling for `ChatWidget`. *)
module Chatwidget_connectors = struct
  let upstream_lines = 514
  let constants = [
    ("NEXT_CONNECTOR_SCOPE_GENERATION", "AtomicU64::new(1)");
  ]
  let enums = [
    ("ConnectorsCacheState", [
       "Uninitialized"; "Loading"; "Ready"; "Failed";
     ]);
  ]
  let structs = [
    ("ConnectorsState", [
       "cache: ConnectorsCacheState"; "partial_snapshot: Option<ConnectorsSnapshot>"; "prefetch_in_flight: bool"; "force_refetch_pending: bool";
       "pending_notification: Option<Vec<AppInfo>>"; "notification_error_retry_in_flight: bool"; "mention_snapshot: Option<ConnectorsSnapshot>"; "installed_app_ids: HashSet<String>";
       "notified_installed_app_ids: Option<HashSet<String>>"; "mention_refresh_in_flight: bool"; "mention_refresh_pending: Option<bool>"; "locally_disabled: HashSet<String>";
       "generation: ConnectorScopeGeneration";
     ]);
  ]
  let functions_in_order = [
    "refresh_connectors"; "refresh_connector_directory_after_notification"; "connector_scope_generation";
    "invalidate_connector_scope"; "queue_connectors_refresh"; "begin_connectors_refresh";
    "connectors_enabled"; "connectors_for_mentions"; "add_connectors_output";
    "open_connectors_loading_popup"; "open_connectors_popup"; "connectors_loading_popup_params";
    "connectors_error_popup_params"; "connectors_popup_params"; "refresh_connectors_popup_if_open";
    "connector_brief_description"; "connector_status_label"; "connector_description";
    "on_connectors_loaded"; "update_connector_enabled";
  ]
  let match_arms_in_order = [
    "ConnectorsCacheState::Ready(snapshot)";
    "ConnectorsCacheState::Failed(err)";
    "ConnectorsCacheState::Loading | ConnectorsCacheState::Uninitialized";
    "Some(description)";
    "None";
    "Ok(snapshot)";
    "Err(_)";
    "Ok(mut snapshot)";
    "Err(err)";
  ]
  let app_events_in_order = [
    "FetchConnectorsList"; "RefreshConnectors"; "OpenAppLink";
    "InsertHistoryCell";
  ]
  let wording = [
    "Apps are disabled.";
    "Enable the apps feature to use $ or /apps.";
    "No apps available.";
    "Apps";
    "Loading installed and available apps...";
    "Loading apps...";
    "This updates when the full list is ready";
    "Failed to load apps.";
    "App directory unavailable";
    "Retry the failed app directory request, or press Esc to continue";
    "Retry";
    "Reload installed and available apps";
    "Use $ to insert an installed app into your prompt.";
    "Installed {installed} of {total} available apps.";
    "{status_label} · Press Enter to open the app page to install, manage, or enable/disable this app";
    "{status_label} · Press Enter to open the app page to install this app";
    "{status_label} · App link unavailable";
    "Manage this app in your browser.";
    "Install this app in your browser, then reload Codex.";
    "Type to search apps";
    "Installed";
    "Installed · Disabled";
    "Can be installed";
    "failed to refresh apps list; retaining current apps snapshot: {err}";
    "failed to load full apps list; falling back to installed apps snapshot: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/pets.rs (478 upstream lines) ---- *)
(* Chat widget helpers for ambient terminal pets and the pets picker. *)
module Chatwidget_pets = struct
  let upstream_lines = 478
  let constants = [
    ("NEXT_PET_LOAD_ID", "AtomicU64::new( 1)");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "next_pet_load_id"; "pets_enabled"; "sync_pets_enabled";
    "configured_pet_id"; "start_configured_pet_load_if_needed"; "tick_ambient_pet";
    "set_ambient_pet_notification"; "disable_ambient_pet_for_session"; "ambient_pet_draw";
    "ambient_pet_request"; "ambient_pet_wrap_reserved_cols"; "history_wrap_width";
    "pet_picker_preview_draw"; "should_clear_pet_picker_preview_image"; "fail_pet_picker_preview_render";
    "open_pets_picker"; "select_pet_by_id"; "warn_if_pets_unsupported";
    "pet_image_support"; "set_tui_pet"; "finish_configured_pet_load";
    "set_tui_pet_loaded"; "apply_ambient_pet_image_support_override_for_tests"; "start_pet_picker_preview";
    "finish_pet_picker_preview_load"; "show_pet_selection_loading_popup"; "finish_pet_selection_loading_popup";
    "set_pet_image_support_for_tests"; "install_test_ambient_pet_for_tests"; "spawn_pet_load";
  ]
  let match_arms_in_order = [
    "ProgramStatus::Idle";
    "ProgramStatus::Working";
    "ProgramStatus::Blocked(_)";
    "ProgramStatus::Done";
    "ProgramStatus::Error";
    "TuiPetAnchor::Composer";
    "TuiPetAnchor::ScreenBottom";
    "Ok(ambient_pet)";
    "Err(err)";
    "Ok(pet)";
    "Err(message)";
    "Ok(runtime)";
  ]
  let app_events_in_order = [
    "ConfiguredPetLoaded"; "PetSelected"; "PetPreviewLoaded";
  ]
  let wording = [
    "Pets unavailable";
    "Close";
    "Failed to load configured pet: {err}";
    "Loading Pet";
    "Preparing the terminal pet.";
    "Loading selected pet...";
    "failed to start pet load runtime";
    "failed to start pet load runtime: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/status_controls.rs (465 upstream lines) ---- *)
(* Status output and setup controls for `ChatWidget`.  Rendering deta *)
(* ils live in `status_surfaces`; this module owns the mutable widget *)
(*  entrypoints that apply status state, open setup views, and update *)
(*  the open `/status` report. *)
module Chatwidget_status_controls = struct
  let upstream_lines = 465
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "set_status"; "set_status_header"; "status_line_area";
    "set_status_line"; "set_active_agent_label"; "refresh_status_line";
    "cancel_status_line_setup"; "setup_status_line"; "preview_terminal_title";
    "revert_terminal_title_setup_preview"; "cancel_terminal_title_setup"; "setup_terminal_title";
    "set_status_line_branch"; "set_status_line_git_summary"; "show_status";
    "dismiss_status_view"; "finish_status_rate_limit_refresh"; "open_status_line_setup";
    "open_terminal_title_setup"; "status_surface_preview_data"; "terminal_title_preview_data";
    "status_line_context_window_size"; "status_line_context_remaining_percent"; "status_line_context_used_percent";
    "status_line_total_usage"; "status_line_limit_display"; "status_line_reasoning_effort_label";
  ]
  let match_arms_in_order = [
    "StatusDetailsCapitalization::CapitalizeFirst";
    "StatusDetailsCapitalization::Preserve";
    "None | Some(ReasoningEffortConfig::None)";
    "Some(effort)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Status line setup canceled by user";
    "status line setup confirmed with items: {items:#?}, use_theme_colors: {use_theme_colors}";
    "Terminal title setup canceled by user";
    "terminal title setup confirmed with items: {items:#?}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/thread_usage.rs (461 upstream lines) ---- *)
(* Demand-driven estimated-cost state for the currently visible enter *)
(* prise thread. *)
module Chatwidget_thread_usage = struct
  let upstream_lines = 461
  let constants : (string * string) list = []
  let enums = [
    ("ThreadUsageOutcome", [
       "Available"; "Disabled";
     ]);
  ]
  let structs = [
    ("SelectedThreadUsage", [
       "credits: bool"; "estimated_cost: bool";
     ]);
    ("ThreadUsageState", [
       "thread_id: Option<ThreadId>"; "estimate: Option<ThreadUsage>"; "pending_request_id: Option<Uuid>"; "requested: bool";
       "feature_disabled: bool"; "status_requested: bool"; "retry_attempts: usize"; "retry_due_at: Option<Instant>";
       "settlement_attempts: usize"; "settlement_baseline_credits_micros: Option<i64>"; "settlement_baseline_usd_micros: Option<i64>"; "settlement_request_id: Option<Uuid>";
       "settlement_refresh_due_at: Option<Instant>"; "replaying_turn_completion: bool";
     ]);
  ]
  let functions_in_order = [
    "refresh_billing_plan"; "clear_thread_usage_state"; "ensure_thread_usage_requested";
    "refresh_thread_usage_after_turn"; "refresh_thread_usage_if_settlement_due"; "request_thread_usage_for_status";
    "cancel_thread_usage_polling"; "is_pending_thread_usage"; "finish_thread_usage_refresh";
    "status_line_thread_credits_micros"; "status_line_thread_cost_micros"; "estimated_thread_usage";
    "request_thread_usage"; "thread_usage_is_available"; "has_native_usd_thread_usage";
    "thread_usage_is_selected"; "selected_thread_usage"; "schedule_next_thread_usage_settlement";
    "schedule_thread_usage_retry";
  ]
  let match_arms_in_order = [
    "Ok(ThreadUsageOutcome::Disabled)";
    "Ok(ThreadUsageOutcome::Available(mut usage))";
    "(Some(previous), Some(current))";
    "(previous, current)";
    "Err(err)";
    "Ok(StatusLineItem::ThreadCredits)";
    "Ok(StatusLineItem::EstimatedThreadCost)";
    "Ok(_) | Err(_)";
    "Ok(TerminalTitleItem::ThreadCredits)";
    "Ok(TerminalTitleItem::EstimatedThreadCost)";
  ]
  let app_events_in_order = [
    "RefreshThreadUsage";
  ]
  let wording = [
    "thread usage response referred to another thread";
    "failed to fetch estimated thread usage";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/tool_requests.rs (461 upstream lines) ---- *)
(* Interactive tool request surfaces for `ChatWidget`.  This module o *)
(* wns approval, permission, elicitation, and user-input prompts that *)
(*  block on user decisions. *)
module Chatwidget_tool_requests = struct
  let upstream_lines = 461
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "on_exec_approval_request"; "on_apply_patch_approval_request"; "on_guardian_assessment";
    "on_elicitation_request"; "on_request_user_input"; "on_request_permissions";
    "handle_exec_approval_now"; "handle_apply_patch_approval_now"; "handle_elicitation_request_now";
    "push_approval_request"; "push_user_verification_request"; "push_mcp_server_elicitation_request";
    "handle_request_user_input_now"; "handle_request_permissions_now";
  ]
  let match_arms_in_order = [
    "GuardianAssessmentAction::Command { command, .. }";
    "GuardianAssessmentAction::Execve { program, argv, .. }";
    "GuardianAssessmentAction::WriteStdin { .. }";
    "GuardianAssessmentAction::ApplyPatch { files, .. }";
    "GuardianAssessmentAction::NetworkAccess { target, .. }";
    "GuardianAssessmentAction::RequestPermissions { reason, .. }";
    "| GuardianAssessmentAction::RequestPermissions { .. }";
    "GuardianAssessmentAction::Command { .. }";
    "GuardianAssessmentAction::Execve { .. }";
    "[change]";
    "changes";
    "| McpServerElicitationRequest::Url { .. }";
    "(1, Some(summary))";
    "(1, None)";
    "(count, _)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "apply_patch touching {}";
    "apply_patch touching {} files";
    "network access to {target}";
    "MCP {tool_name} on {label}";
    "permission request";
    "codex could {}";
    "codex could call MCP tool {server}.{tool_name}";
    "codex could access {target}";
    "codex could request permissions";
    "codex to {}";
    "codex to call MCP tool {server}.{tool_name}";
    "codex to access {target}";
    "codex to request permissions";
    "send terminal input";
    "network access to {}";
    "Question requested";
    "{count} questions requested";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- chatwidget/constructor.rs (453 upstream lines) ---- *)
(* Construction and initial wiring for `ChatWidget`. *)
module Chatwidget_constructor = struct
  let upstream_lines = 453
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "view_id"; "event_sender"; "rebind_parked_view";
    "park_view"; "leave_focus"; "set_dot_typing";
    "new_for_dot"; "new_with_app_event"; "new_with_op_target";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let wording = [
    "Your Dot";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

let covered_files = [
  "src/chatwidget/realtime.rs";
  "src/chatwidget/plugin_catalog.rs";
  "src/chatwidget/status_surfaces.rs";
  "src/chatwidget/user_messages.rs";
  "src/chatwidget/input_restore.rs";
  "src/chatwidget/plugins.rs";
  "src/chatwidget/replay.rs";
  "src/chatwidget/streaming.rs";
  "src/chatwidget/interaction.rs";
  "src/chatwidget/protocol.rs";
  "src/chatwidget/settings.rs";
  "src/chatwidget/rate_limits.rs";
  "src/chatwidget/model_popups.rs";
  "src/chatwidget/input_submission.rs";
  "src/chatwidget/rendering.rs";
  "src/chatwidget/turn_runtime.rs";
  "src/chatwidget/quick_dials.rs";
  "src/chatwidget/usage.rs";
  "src/chatwidget/input_flow.rs";
  "src/chatwidget/session_flow.rs";
  "src/chatwidget/reconnect.rs";
  "src/chatwidget/command_lifecycle.rs";
  "src/chatwidget/backend_banners.rs";
  "src/chatwidget/skills.rs";
  "src/chatwidget/permission_popups.rs";
  "src/chatwidget/connectors.rs";
  "src/chatwidget/pets.rs";
  "src/chatwidget/status_controls.rs";
  "src/chatwidget/thread_usage.rs";
  "src/chatwidget/tool_requests.rs";
  "src/chatwidget/constructor.rs";
]
let covered_count = 31

(* ==== Hand-transcribed core semantics (chatwidget) ==== *)

(* chatwidget/realtime.rs: WebRTC voice phase machine and
   bounded transcript retention. *)
type realtime_phase = Inactive | Starting | Active | Stopping

let realtime_transition phase event =
  match (phase, event) with
  | Inactive, `Start -> Starting
  | Starting, `Connected -> Active
  | Starting, `Stop -> Stopping
  | Active, `Stop -> Stopping
  | Stopping, `Stopped -> Inactive
  | Starting, `Failed -> Inactive
  | Active, `System_sleep -> Stopping
  | _ -> phase

let realtime_is_running = function Starting | Active -> true | _ -> false
let max_transcript_bytes = 1024
let max_pending_transcript_cells = 32
let max_replay_transcript_cells = max_pending_transcript_cells + 2
let max_pending_speech_deliveries = 16
let max_retained_delegated_reasoning_turns = 16
let max_pending_speech_item_bytes = 64 * 1024
let max_pending_speech_turn_id_bytes = 512
let max_speakable_final_tokens = 990

type pending_speech_state = Awaiting_turn | Queued | Accepted

(* chatwidget/status_surfaces.rs: terminal-title spinner
   ticks every 100ms; action-required prefix blinks at 1s
   between the two verbatim prefixes. *)
let terminal_title_spinner_interval_ms = 100
let terminal_title_action_required_interval_ms = 1000
let action_required_prefix visible =
  if visible then "[ ! ] Action Required" else "[ . ] Action Required"

(* chatwidget/plugin_catalog.rs marketplace tabs. *)
type marketplace_product =
  | Openai_curated
  | Workspace
  | Shared_with_me
  | Shared_with_me_link
  | Local
  | Other

let marketplace_label = function
  | Openai_curated -> Some "OpenAI Curated"
  | Workspace -> Some "Workspace"
  | Shared_with_me -> Some "Shared with me"
  | Shared_with_me_link -> Some "Shared with me (link)"
  | Local -> Some "Local"
  | Other -> None

let installed_plugins_tab_id = "installed-plugins"
let marketplace_tab_id_prefix = "marketplace:"
let openai_curated_tab_id = "marketplace:openai-curated"
let plugin_row_prefix_width = 6
let apps_help_article_url =
  "https://help.openai.com/en/articles/11487775-apps-in-chatgpt"

let personal_marketplace_relative_path = ".agents/plugins/marketplace.json"

(* chatwidget/interaction.rs verbatim steer guard. *)
let review_steer_unavailable_message =
  "Steer messages aren't supported during /review. Press Ctrl+C now to cancel the review."

(* chatwidget/protocol.rs + streaming.rs order: server
   notification -> turn/item started -> deltas (agent
   message, plan, reasoning) -> item completed -> turn
   completed; flush answer/plan streams before finalize. *)
let protocol_notification_order =
  [
    "handle_server_notification";
    "handle_item_started_notification";
    "on_agent_message_delta";
    "on_plan_delta";
    "on_agent_reasoning_delta";
    "handle_item_completed_notification";
    "finalize_completed_assistant_message";
    "handle_turn_completed_notification";
  ]
