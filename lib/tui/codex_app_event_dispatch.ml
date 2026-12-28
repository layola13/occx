(* Dispatch handler bodies: decision / order / wording.
   Upstream: app/event_dispatch.rs + app/event_dispatch/
   legacy.rs at 52baeae. Module doc verbatim semantics:
   "Every new event must go through the synchronous match in
   dispatch_event. For requests, use AppEventSender::
   send_when_ready to deliver a scoped completion. Keep the
   event loop free to handle input and draw while the worker
   is running." Dispatch = Done(AppRunControl) |
   Legacy(Box<LegacyEvent>) -- "Existing transitions that
   still borrow the app across an await. Only the exhaustive
   dispatcher can construct one. Shrink this set as
   transitions move to completion events."
   SHUTDOWN_FIRST_EXIT_TIMEOUT = 2s.
   Below: per handler fn, in source order, the ordered
   cond/effect/text sequence of its body (conditions and
   early returns = decisions; send/submit_op/spawn/await =
   async wiring order; text = verbatim UI wording). This is
   the handler-body transcription; typed payloads/arms are
   codex_app_event_payload, bus shape codex_app_event.
   ococ reuse: none for codex dispatch semantics (lion
   criterion: codex-named surface rewritten); wiring target
   is mini/mini_live event loop + bus.ml shape at integration
   (CONTRACT section 6, no dune dep). *)

let shutdown_first_exit_timeout_secs = 2

type dispatch_result = Done | Legacy

(* (file, handler, [(kind, verbatim line or wording)]) *)
let handler_bodies : (string * string * (string * string) list) list = [
  ("app/event_dispatch.rs", "finish_thread_input_drain", [
    ("cond", "if tui");
    ("cond", "return;");
    ("cond", "if let ThreadTransition::PromptReverted(thread_id) = transition");
  ]);
  ("app/event_dispatch.rs", "handle_event", [
    ("cond", "let Some(event) = self.route_thread_view_event(tui, app_server, event) else {");
    ("cond", "return Box::pin(async { Ok(AppRunControl::Continue) });");
    ("cond", "if let AppEvent::Dot(event) = event {");
    ("cond", "return Box::pin(async move {");
    ("cond", "if !self.reconnect.offline || matches!(event, crate::dot::Event::PresentHistory(..))");
    ("effect", "self.handle_dot(tui, app_server, event).await?;");
    ("cond", "match self.dispatch_event(tui, app_server, event)? {");
    ("effect", "crate::boxed_future!(self.run_legacy_event(tui, app_server, *pending)).await");
  ]);
  ("app/event_dispatch.rs", "dispatch_event", [
    ("effect", "let from_agents_overview = matches!(event, AppEvent::ForkAgentsOverviewThreadReady { .. });");
    ("effect", "let event = if let AppEvent::ForkAgentsOverviewThreadReady { thread_id } = event {");
    ("cond", "if self.current_displayed_thread_id() != Some(thread_id)");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("effect", "AppEvent::ForkCurrentSession { name: None }");
    ("cond", "if matches!(event, AppEvent::RevertSessionForPromptEdit { .. }) {");
    ("cond", "if matches!(event, AppEvent::ForkCurrentSession { .. }) {");
    ("cond", "if self.reconnect.offline && matches!(event, AppEvent::Exit(ExitMode::ShutdownFirst)) {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Exit(ExitReason::UserRequested)));");
    ("cond", "if self.reconnect.offline && matches!(event, AppEvent::OpenFeedback) {");
    ("text", "Thread ID unavailable.");
    ("text", "Thread ID {id}");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Reconnect and retry /feedback.");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if self.reconnect.offline");
    ("effect", "AppEvent::DynamicToolThreadStarted { .. }");
    ("effect", "| AppEvent::DynamicToolResumeFailed { .. }");
    ("effect", "| AppEvent::ResolveCloudTaskRead { .. }");
    ("effect", "| AppEvent::TaskToolsAvailable { .. }");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if self.reconnect.offline");
    ("effect", "AppEvent::RetryReconnect");
    ("effect", "| AppEvent::CloudAccountAccessLost { .. }");
    ("effect", "| AppEvent::CloudAccountLoginChecked { .. }");
    ("effect", "| AppEvent::CloudAccountSkillsLoaded { .. }");
    ("effect", "| AppEvent::ExitFromReconnect");
    ("effect", "| AppEvent::OpenDaemonMenu");
    ("effect", "| AppEvent::OpenWarnings");
    ("effect", "| AppEvent::StatusLineSetup { .. }");
    ("effect", "| AppEvent::OpenStatuslinePicker(_)");
    ("effect", "| AppEvent::CloseStatuslinePicker(_)");
    ("effect", "| AppEvent::ChooseStatuslineProvider { .. }");
    ("effect", "| AppEvent::CreateCustomStatusline { .. }");
    ("effect", "| AppEvent::StatuslinePicker { .. }");
    ("effect", "| AppEvent::StatusLineSetupCancelled");
    ("effect", "| AppEvent::TerminalTitleSetup { .. }");
    ("effect", "| AppEvent::TerminalTitleSetupPreview { .. }");
    ("effect", "| AppEvent::TerminalTitleSetupCancelled");
    ("effect", "| AppEvent::OpenConfigEditor(_)");
    ("effect", "| AppEvent::Provider(_)");
    ("effect", "| AppEvent::SyntaxThemeSelected { .. }");
    ("effect", "| AppEvent::SyntaxThemePreviewed");
    ("effect", "| AppEvent::OpenKeymapActionMenu { .. }");
    ("effect", "| AppEvent::OpenKeymapReplaceBindingMenu { .. }");
    ("effect", "| AppEvent::OpenKeymapCapture { .. }");
    ("effect", "| AppEvent::OpenKeymapDebug");
    ("effect", "| AppEvent::KeymapCaptured { .. }");
    ("effect", "| AppEvent::KeymapCleared { .. }");
    ("effect", "| AppEvent::TestConfigNotification");
    ("effect", "| AppEvent::SendConfigTestNotification { .. }");
    ("effect", "| AppEvent::SaveConfigPreference(_)");
    ("effect", "| AppEvent::SaveReasoningSummary { .. }");
    ("effect", "| AppEvent::RefreshConfigReasoningSummary");
    ("effect", "| AppEvent::CopyWarning(_)");
    ("effect", "| AppEvent::UpdateWarnings { .. }");
    ("effect", "| AppEvent::CopySelection { .. }");
    ("effect", "| AppEvent::SelectTranscriptCopy { .. }");
    ("effect", "| AppEvent::ResumeQueuedInput(_)");
    ("effect", "| AppEvent::TranscriptCopyClosed");
    ("effect", "| AppEvent::ConfirmDaemonUpdate(_)");
    ("effect", "| AppEvent::RunDaemonUpdate(_)");
    ("effect", "| AppEvent::ThreadInterruptFailed(_)");
    ("effect", "| AppEvent::OlderThreadHistoryLoaded { .. }");
    ("effect", "| AppEvent::InsertHistoryCell(_)");
    ("effect", "| AppEvent::CloudFeedbackReady(..)");
    ("effect", "| AppEvent::InsertRecoveredHistoryCell { .. }");
    ("effect", "| AppEvent::CompleteBackgroundCommand(_)");
    ("effect", "| AppEvent::CommitRealtimeTranscriptHistory");
    ("effect", "| AppEvent::SideCreated { .. }");
    ("effect", "| AppEvent::SideChatRemovalFinished { .. }");
    ("effect", "| AppEvent::SideChatArchived { .. }");
    ("effect", "| AppEvent::SavedChatPrepared { .. } | AppEvent::SavedChatReleased { .. }");
    ("effect", "| AppEvent::StartQueuedSavedChat");
    ("effect", "| AppEvent::OpenSidebarAgent { .. }");
    ("effect", "| AppEvent::OpenSidebarDocument { .. }");
    ("effect", "| AppEvent::OpenModelSidebarDocument { .. }");
    ("effect", "| AppEvent::SidebarDocumentResolved { .. }");
    ("effect", "| AppEvent::SidebarDocumentLoaded { .. }");
    ("effect", "| AppEvent::SidebarFilesLoaded { .. }");
    ("effect", "| AppEvent::SavedSideChatsLoaded { .. }");
    ("effect", "| AppEvent::ThreadReplayFinished(_)");
    ("effect", "| AppEvent::ResetTranscriptForThreadSwitch");
    ("effect", "| AppEvent::ResetTranscriptForThreadSwitchPreservingScreen");
    ("effect", "| AppEvent::FinishPromptRevert { .. }");
    ("effect", "| AppEvent::ManagedWorktreeCreated(_)");
    ("effect", "| AppEvent::AgentsOverviewWorktreeCreated(_)");
    ("effect", "| AppEvent::ConfirmAgentsOverviewAction { action: AgentsOverviewAction::Archive, .. }");
    ("effect", "| AppEvent::RunAgentsOverviewAction { action: AgentsOverviewAction::Archive, .. }");
    ("effect", "| AppEvent::ToggleAgentsOverviewPin { .. }");
  ]);
  ("app/event_dispatch.rs", "apply_keymap_capture", [
    ("effect", "self.chat_widget.add_error_message(err);");
    ("cond", "return;");
    ("effect", "self.chat_widget.add_info_message(message, /*hint*/ None);");
    ("cond", "return;");
    ("cond", "return;");
    ("text", "tui.keymap.{context}.{action}");
    ("effect", ".await");
    ("effect", ".await");
    ("cond", "match save {");
    ("effect", "self.chat_widget.add_info_message(message, /*hint*/ None);");
    ("text", "failed to persist keymap binding");
    ("text", "Failed to save shortcut: {err}");
  ]);
  ("app/event_dispatch.rs", "refresh_plugin_mentions_after_config_write", [
    ("effect", "self.chat_widget.submit_op(AppCommand::reload_user_config());");
  ]);
  ("app/event_dispatch.rs", "apply_keymap_clear", [
    ("effect", "self.chat_widget.add_error_message(err);");
    ("cond", "return;");
    ("effect", ".add_error_message(format!(\"Failed to refresh shortcuts: {err}\"));");
    ("text", "Failed to refresh shortcuts: {err}");
    ("cond", "return;");
    ("cond", "match ConfigEditsBuilder::for_config_path(self.local_settings.user_config_path.as_path())");
    ("effect", ".await");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Removed custom shortcut for `{context}.{action}`.");
    ("text", "failed to clear keymap binding");
    ("text", "Failed to remove shortcut: {err}");
  ]);
  ("app/event_dispatch.rs", "handle_exit_mode", [
    ("cond", "for (_, task) in std::mem::take(&mut self.threads.dynamic_tool_tasks) {");
    ("text", "TUI disconnected while handling a dynamic tool call");
    ("effect", "let _ = pending.send(());");
    ("effect", "let _ = tokio::time::timeout(Duration::from_secs(/*secs*/ 3), pending.closed()).await;");
    ("cond", "match mode {");
    ("cond", "if !self.threads.side_threads.is_empty()");
    ("effect", ".await");
    ("text", "timed out waiting for side-conversation shutdown");
    ("cond", "if self.pending_shutdown_exit_thread_id.is_some()");
    ("cond", "if tokio::time::timeout(");
    ("effect", ".await");
    ("text", "timed out waiting for app-server thread shutdown");
    ("effect", "self.stop_realtime_conversation(app_server).await;");
  ]);
  ("app/event_dispatch.rs", "reset_after_leaving_thread", [
    ("effect", ".send(AppEvent::ResetTranscriptForThreadSwitch);");
    ("effect", "self.reset_thread_event_state().await;");
  ]);
  ("app/event_dispatch.rs", "archive_current_thread", [
    ("cond", "let Some(thread_id) = self.current_displayed_thread_id() else {");
    ("effect", ".add_error_message(\"A thread must start before it can be archived.\".to_string());");
    ("text", "A thread must start before it can be archived.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.threads.overview.blocks_archive(key) {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.threads.side_threads.contains_key(&thread_id) {");
    ("effect", "self.chat_widget.add_error_message(");
    ("effect", "\"'/archive' is unavailable in side conversations. Press Ctrl+C to return to the main thread first.\"");
    ("text", "'/archive' is unavailable in side conversations. Press Ctrl+C to return to the main thread first.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if show_progress {");
    ("text", "Archiving…");
    ("cond", "if let Err(error) = (|| -> Result<_> {");
    ("text", "failed to render archive progress");
    ("effect", ".await;");
    ("cond", "if show_progress {");
    ("cond", "if !cleaned_up {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if let Err(error) = self");
    ("effect", ".await");
    ("effect", ".add_error_message(format!(\"Failed to archive current thread: {error}\"));");
    ("text", "Failed to archive current thread: {error}");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", "self.capture_session_inputs().await;");
    ("effect", "self.reset_after_leaving_thread(tui).await;");
    ("effect", ".await");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch.rs", "resume_archive_work", [
    ("cond", "if let Some((source, hold)) = input");
  ]);
  ("app/event_dispatch.rs", "reset_removed_voice", [
    ("cond", "if let Some(job) = self");
    ("effect", "let _ = ready.send(owned && self.take_voice_stop().is_some());");
  ]);
  ("app/event_dispatch.rs", "queue_archive", [
    ("cond", "if let Some(source) = self.thread_views.current_key()");
    ("effect", "let (result, overview) = operation.await;");
    ("effect", "let _ = outcome_tx.send(result.clone().map(|()| detached));");
    ("effect", "tx.send(AppEvent::ArchiveFinished {");
    ("cond", "if futures::poll!(archive.as_mut()).is_pending() {");
    ("effect", "tokio::spawn(archive);");
  ]);
  ("app/event_dispatch.rs", "delete_current_thread", [
    ("cond", "let Some(thread_id) = self.current_displayed_thread_id() else {");
    ("effect", ".add_error_message(\"A thread must start before it can be deleted.\".to_string());");
    ("text", "A thread must start before it can be deleted.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.threads.side_threads.contains_key(&thread_id) {");
    ("effect", "self.chat_widget.add_error_message(");
    ("effect", "\"'/delete' is unavailable in side conversations. Press Ctrl+C to return to the main thread first.\"");
    ("text", "'/delete' is unavailable in side conversations. Press Ctrl+C to return to the main thread first.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if !self");
    ("effect", ".await");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", ".await?;");
    ("effect", ".await");
    ("effect", ".await;");
    ("effect", "self.discard_thread_local_state(thread_id).await;");
    ("effect", ".await;");
    ("effect", "self.reset_after_leaving_thread(tui).await;");
    ("effect", ".add_error_message(format!(\"Failed to delete current thread: {err:#}\"));");
    ("text", "Failed to delete current thread: {err:#}");
  ]);
  ("app/event_dispatch/legacy.rs", "run_legacy_event", [
    ("cond", "if verify_daemon {");
    ("effect", "self.verify_managed_daemon().await;");
    ("cond", "match event {");
    ("effect", "AppEvent::OpenDaemonMenu => {");
    ("effect", "codex_app_server_daemon::ensure_updates_allowed().await.err().map(|error| error.to_string())");
    ("effect", "AppEvent::ConfirmDaemonUpdate(source) => {");
    ("cond", "match codex_app_server_daemon::ensure_updates_allowed().await {");
    ("effect", "Err(error) => self.chat_widget.add_error_message(error.to_string()),");
    ("effect", "AppEvent::RunDaemonUpdate(source) => {");
    ("cond", "if let Err(error) = codex_app_server_daemon::ensure_updates_allowed().await {");
    ("effect", "self.chat_widget.add_error_message(error.to_string());");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "return Ok(self.handle_exit_mode(app_server, ExitMode::Immediate).await);");
    ("effect", "AppEvent::UserVerificationApproved { prompt_cancelled, thread_id, server_name, request_id } => {");
    ("cond", "if !prompt_cancelled.is_cancelled() {");
    ("effect", "Box::pin(self.start_user_verification(app_server, thread_id, server_name, request_id, prompt_cancelled)).await?;");
    ("effect", "AppEvent::UserVerificationFinished { prompt_cancelled, backend_id: _, thread_id, server_name, request_id, attempt_id, result } => {");
    ("cond", "if !prompt_cancelled.is_cancelled() {");
    ("effect", "Box::pin(self.finish_user_verification(app_server, thread_id, server_name, request_id, attempt_id, result)).await?;");
    ("effect", "AppEvent::ContinueMisalignment(review) => {");
    ("effect", "self.continue_misalignment(app_server, review).await;");
    ("effect", "AppEvent::ChooseNewSessionCheckout { name }");
    ("effect", "| AppEvent::NewSession { name }");
    ("effect", "| AppEvent::NewSessionInCurrentWorktree { name } => {");
    ("effect", ".await;");
    ("cond", "if self.chat_widget.has_misalignment_policy_violation() {");
    ("effect", "AppEvent::ContinueProviderChat { thread_id } => {");
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id)");
    ("text", "our previous conversation");
    ("text", "“{name}”");
    ("effect", "\"Read {name} and let’s continue where we left off.\\n\\nSaved conversation: {}\",");
    ("text", "Read {name} and let’s continue where we left off.\\n\\nSaved conversation: {}");
    ("effect", ".await;");
    ("cond", "if self");
    ("effect", "AppEvent::StartupThreadStarted { result, cloud_environment, .. } => {");
    ("effect", "self.handle_startup_thread_started(app_server, result).await?;");
    ("cond", "if let Some(thread_id) = thread_id");
    ("effect", "AppEvent::ChooseStatuslineProvider { scan, id, key } => self.choose_statusline_provider(scan, id, key, app_server).await,");
    ("effect", "AppEvent::CreateCustomStatusline { backend, thread_id, key } => {");
    ("cond", "if app_server.thread_params_mode() != crate::ThreadParamsMode::Cloud");
    ("effect", "crate::boxed_future!(self.start_statusline_authoring(tui, app_server)).await;");
    ("cond", "if self.current_displayed_thread_id() != thread_id {");
    ("effect", "AppEvent::StatuslineRead(event) => {");
    ("effect", "self.thread_views.current_mut().chat_widget.handle_statusline_read(event, app_server, &self.statusline_metrics).await;");
    ("effect", "AppEvent::OlderThreadHistoryLoaded { key, cursor, result } => {");
    ("cond", "if key.backend_id != app_server.backend_id() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if let Err(err) = self");
    ("effect", ".await");
    ("text", "failed to load older transcript history");
    ("effect", "AppEvent::OpenWarnings => self.open_warnings(),");
    ("effect", "AppEvent::ExportTranscript { destination, loaded_only } => {");
    ("cond", "if let Err(error) = self.export_transcript(tui, app_server, destination, loaded_only).await {");
    ("text", "Export failed: {error}");
    ("cond", "if self.chat_widget.no_modal_or_popup_active() {");
    ("effect", "AppEvent::ClearUi { name } => {");
    ("effect", ".await;");
    ("effect", "AppEvent::ImplementPlanInFreshSession { plan } => {");
    ("effect", "crate::boxed_future!(self.implement_plan_in_fresh_session(tui, app_server, plan)).await?;");
    ("effect", "AppEvent::OpenExternalAgentConfigMigration => {");
    ("cond", "match crate::external_agent_config_migration::flow::handle_external_agent_config_migration_prompt(");
    ("effect", ".await");
    ("effect", "self.chat_widget.add_info_message(");
    ("cond", "return Err(err.into());");
    ("effect", "self.chat_widget.add_error_message(error_message);");
    ("effect", "AppEvent::ResumeUnarchivedThread(thread_id) => {");
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id)");
    ("effect", "archived_thread::resume_after_unarchive(self, tui, app_server, thread_id).await;");
    ("effect", "AppEvent::ResumeSessionByIdOrName(id_or_name) => {");
    ("cond", "match crate::lookup_session_target_with_app_server(");
    ("effect", ".await");
    ("cond", "return self");
    ("effect", ".await;");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "No saved chat found matching '{id_or_name}'.");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Run /resume without an ID and select the Cloud chat from the picker.");
    ("cond", "if !self.recover_transport_error(&err) {");
    ("effect", "self.chat_widget.add_error_message(err.to_string());");
    ("effect", "AppEvent::ArchiveCurrentThread => {");
    ("cond", "return self.archive_current_thread(tui, app_server).await;");
    ("effect", "AppEvent::RequestSideArchive(target) => {");
    ("effect", "sidebar_close::confirm_archive(self, target).await;");
    ("effect", "AppEvent::ArchiveSideThread { thread_id, key } => {");
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id) {");
    ("cond", "if let Err(err) = crate::boxed_future!(sidebar_close::execute(self, tui, app_server, thread_id, sidebar_close::Action::Archive)).await");
    ("effect", "self.chat_widget.add_error_message(err.to_string());");
    ("effect", "AppEvent::ArchiveFinished { backend_id, thread_id, result, mut overview } => {");
    ("cond", "if let Some(mut archive) = self.threads.overview.pending_archives.remove(&key) {");
  ]);
]

let handler_count = 14

let handlers_of_file f =
  List.filter_map
    (fun (file, name, _) -> if file = f then Some name else None)
    handler_bodies

let body_of name =
  List.find_map
    (fun (_, n, ev) -> if n = name then Some ev else None)
    handler_bodies

let texts_of name =
  match body_of name with
  | None -> []
  | Some ev ->
      List.filter_map
        (fun (k, t) -> if k = "text" then Some t else None)
        ev

(* Match-arm handler bodies of the exhaustive dispatcher:
   (file, arm pattern verbatim first line, ordered
   cond/effect/text sequence). Arm order = dispatch
   evaluation order; Legacy arms are the await-borrowing
   transitions (see header). *)
let arm_bodies : (string * string * (string * string) list) list = [
  ("app/event_dispatch.rs", "AppEvent::SystemSleep => {", [
    ("cond", "if let Some(thread_id) = self.voice_owner_thread_id()");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ThreadViewEvent { .. } | AppEvent::BackendCompletion { .. } => {}", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ThreadInterruptFailed(failure) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RetryReconnect => {", [
    ("cond", "if self.can_retry_reconnect() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ExitFromReconnect => {", [
    ("cond", "if self.can_retry_reconnect() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. } => {}", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfirmDaemonRestart => self.confirm_daemon_restart(),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RunDaemonRestart => {", [
    ("cond", "if self.chat_widget.remote_connection.as_ref().is_some_and(|connection| connection.is_managed_daemon)");
    ("effect", "self.daemon_restart = Some(tokio::spawn(codex_app_server_daemon::run(");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ReviewMisalignment(review) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloseMisalignmentReview => self.chat_widget.show_misalignment_policy_precaution(),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SkillsListLoaded { .. } if self.skill_load_warnings.startup_complete => {}", [
    ("effect", "AppEvent::SkillsListLoaded { ref cwd, .. }");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
    ("effect", "AppEvent::PluginMentionsLoaded { backend, request_id, ref cwd, .. }");
    ("cond", "if backend != app_server.backend_id()");
    ("effect", "AppEvent::ChooseNewSessionCheckout { name }");
    ("cond", "if self.chat_widget.managed_worktree_available() =>");
  ]);
  ("app/event_dispatch.rs", "AppEvent::StartManagedWorktree { mode, name } => {", [
    ("cond", "if self.pending_start_managed_worktree.is_some() {");
    ("effect", ".add_error_message(\"A worktree is already being created.\".to_string());");
    ("text", "A worktree is already being created.");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ManagedWorktreeCreated(created) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::BrowseManagedWorktrees => {", [
    ("cond", "if let Some(request) = self.chat_widget.request_managed_worktrees() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ManagedWorktreesLoaded { request, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ManagedWorktreeAction { request, action } => {", [
    ("cond", "if let Some(event) = self.chat_widget.managed_worktree_action(&request, action) {");
    ("effect", "self.app_event_tx.send(event);");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ShowManagedWorktreeActions { request, entry } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfirmManagedWorktreeRemoval { request, root } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RemoveManagedWorktree { request, root } => {", [
    ("cond", "if self.chat_widget.worktree_request_is_current(&request)");
    ("effect", "self.app_event_tx.send_when_ready(async move {");
    ("effect", ".await");
    ("effect", "AppEvent::ManagedWorktreeRemoved { root, result }");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ManagedWorktreeRemoved { root, result } => match result {", [
    ("effect", "Ok(()) => self.chat_widget.add_info_message(");
    ("text", "Removed worktree at {}. Thread history was kept.");
    ("effect", "Err(error) => self.chat_widget.add_error_message(format!(");
    ("text", "Could not remove worktree at {}: {error}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ChangeWorkingDirectory {", [
    ("cond", "if self.pending_working_directory_change.is_some()");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Changing directories requires an idle primary session without queued input.");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Changing directories is not supported for remote workspaces or remote execution environments.");
    ("effect", "let cwd = AbsolutePathBuf::resolve_path_against_base(");
    ("cond", "match std::fs::metadata(cwd.as_path()) {");
    ("effect", ".add_error_message(format!(\"Not a directory: {}\", cwd.display())),");
    ("text", "Not a directory: {}");
    ("effect", "Err(error) => self.chat_widget.add_error_message(format!(");
    ("text", "Cannot access directory {}: {error}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::DynamicToolResumeFailed { backend_id, thread_id, release } => {", [
    ("cond", "if backend_id.is_none_or(|owner| owner == key.backend_id)");
    ("effect", "let _ = release.send(app_server.resume_locks.for_thread(thread_id));");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ResolveCloudTaskRead { caller, target, cloud_epoch, reply } => {", [
    ("effect", "self.resolve_cloud_task_read(app_server, caller, target, cloud_epoch, reply);");
  ]);
  ("app/event_dispatch.rs", "AppEvent::DynamicToolThreadStarted {", [
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if backend_id.is_some_and(|owner| {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if task_tools_available {");
    ("cond", "if !thread.ephemeral");
    ("effect", "let _ = registered.send(());");
  ]);
  ("app/event_dispatch.rs", "AppEvent::DynamicToolCallCompleted { backend_id, generation, request_id, response } => {", [
    ("cond", "if self.threads.dynamic_tool_tasks.get(&key).is_some_and(|task| task.generation == generation)");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenStatuslinePicker(key) => {", [
    ("cond", "if self.chat_widget.active_view_is(crate::bottom_pane::StatusLineSetupView::VIEW_ID) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloseStatuslinePicker(scan) => {", [
    ("cond", "if self.statusline_picker.as_ref().is_some_and(|picker| picker.id == scan) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::StatuslinePicker { scan, updates } => self.finish_statusline_discovery(scan, updates, app_server),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TaskToolsAvailable { backend_id, thread_id } => {", [
    ("cond", "if backend_id == app_server.backend_id() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RequestOlderScrollbackHistory { thread_id } => {", [
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id)");
  ]);
  ("app/event_dispatch.rs", "AppEvent::UpdateWarnings { transcript, dismissed, kept } => {", [
    ("cond", "if !Arc::ptr_eq(&transcript, &self.chat_widget.warning_display_state.transcript) {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "for entry in kept {");
    ("cond", "if state.get(&entry.id) == Some(&entry.details) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CopyWarning(text) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenTranscriptExportFilePrompt { alternative_to, loaded_only } => {", [
    ("cond", "match alternative_to {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ResumeQueuedInput(hold) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TranscriptCopyClosed => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SelectTranscriptCopy { guard } => {", [
    ("cond", "if !view.transcript_view.begin_copy_mode(&view.transcript_cells, Some(guard)) {");
    ("effect", "self.chat_widget.add_info_message(\"Nothing to copy\".into(), /*hint*/ None);");
    ("text", "Nothing to copy");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CopySelection { text, label, format, feedback } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RawOutputModeChanged { enabled } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenResumePicker => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RetryCloudTask(key) => self.retry_cloud_task(key),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FocusCloudTask(_)", [
    ("effect", "| AppEvent::ResumeBackendSession(_)");
    ("effect", "| AppEvent::CycleNewConversationBackend");
    ("effect", "| AppEvent::ChooseCloudEnvironment");
    ("effect", "| AppEvent::StartCloudConversation { .. } => {");
    ("text", "backend selection is handled by the session manager");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ArchivePrimaryChecked(key, removes_primary) => {", [
    ("cond", "if let Some(archive) = self.threads.overview.pending_archives.get_mut(&key) {");
    ("cond", "if !removes_primary {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FinishPromptRevert { thread_id, nth_user_message } => {", [
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id) {");
    ("cond", "if let Some(index) = crate::app_backtrack::nth_user_position(&self.transcript_cells, nth_user_message) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::BeginInitialHistoryReplayBuffer => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::BeginThreadSwitchHistoryReplayBuffer => {", [
    ("cond", "for pane in self.threads.sidebars.values_mut() {");
    ("cond", "if let Some(files) = &mut pane.files {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ResetTranscriptForThreadSwitch => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SidePanePressAfterReplay { peer, thread_id, area, mut press, draft_cursor } => {", [
    ("cond", "if self.pending_thread_switch_resets == 0");
    ("cond", "if let Some(panes) = side_pane::layout(self, tui, size.into()).filter(|panes| panes.passive_thread == peer) {");
    ("cond", "if let Some(cursor) = draft_cursor {");
    ("cond", "if press.modifiers.is_empty() && self.transcript_view.disclosure_hover_area((press.column, press.row).into()).is_some() {");
    ("cond", "if self.handle_passive_transcript_event(tui, app_server, thread_id, &TuiEvent::Mouse(press)) {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if draft_cursor.is_some() {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if self.transcript_view.has_document_link_at((press.column, press.row).into()) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ResetTranscriptForThreadSwitchPreservingScreen => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CommitRealtimeTranscriptHistory => {", [
    ("cond", "for cell in self.chat_widget.take_realtime_transcript_history() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FollowTranscript => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::InsertHistoryCell(mut cell) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::InsertRecoveredHistoryCell { cell, order } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CompleteBackgroundCommand(cell) => self.complete_background_command(tui, cell),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TurnTipReady { thread_id, turn_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::EndInitialHistoryReplayBuffer => {", [
    ("cond", "if tui.is_owned_screen() {");
    ("cond", "if self.pending_thread_switch_resets == 0");
    ("effect", "event @ (AppEvent::ConsolidateAgentMessage { .. }");
    ("effect", "| AppEvent::DiscardCloudFragment { .. }");
    ("effect", "| AppEvent::CorrectFlushedAgentMessage { .. }");
    ("effect", "| AppEvent::ConsolidateProposedPlan(_)) => self.apply_stream_event(tui, event)?,");
  ]);
  ("app/event_dispatch.rs", "AppEvent::StartCommitAnimation => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::StopCommitAnimation => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FatalExitRequest(message) => {", [
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Exit(ExitReason::Fatal(message))));");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ImagesPrepared(id) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CodexOp(AppCommand::ListSkills { .. }) if self.active_thread_id().is_none() => {}", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CodexOp(AppCommand::ListSkills { force_reload, .. })", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud =>");
    ("cond", "if force_reload {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CodexOp(AppCommand::ListSkills { cwd, force_reload: true })", [
    ("cond", "if self.awaiting_side_replay(tui)");
    ("cond", "if &cwd == self.chat_widget.session_cwd() {");
    ("effect", "self.app_event_tx.send_when_ready(async move {");
    ("effect", ".await");
    ("text", "{err:#}");
    ("effect", "AppEvent::SideReplaySkillsLoaded {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CodexOp(AppCommand::RealtimeConversationStop { thread_id })", [
    ("cond", "if self.threads.overview.voice_stop == Some(thread_id) => {}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfirmSafetyBufferedRetry {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::AppendMessageHistoryEntry { thread_id, text } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::LookupMessageHistoryEntry {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::LookupMessageHistoryBatch {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ApproveRecentAutoReviewDenial { thread_id, id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenOrganizationAnnouncement { body } => {", [
    ("text", "Organization announcement");
  ]);
  ("app/event_dispatch.rs", "AppEvent::DiffResult { thread_id, cwd, text } => {", [
    ("cond", "if thread_id != self.chat_widget.thread_id() || &cwd != self.chat_widget.session_cwd() {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("text", "No changes detected.");
    ("text", "D I F F");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAppLink {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::AccountEmailLoaded { request_id, email, workspace, plan_type, chatgpt_identity } => {", [
    ("cond", "if let Some(request) = self.account_email_request_id.take_if(|r| r.id == request_id)");
    ("cond", "for (key, widget) in self.displayed_backend_editors(request.backend_id) {");
    ("cond", "if widget.quota_provider_id() == request.provider_id");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SecuritySetupLoaded { request_id, identity, notice } => {", [
    ("text", "handling security setup notice");
    ("cond", "if request_id == self.chat_widget.security_setup_request_id {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenUrlInBrowser { url } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenDesktopThread { thread_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PetSelected { pet_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PetPreviewRequested { pet_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PetPreviewLoaded { request_id, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfiguredPetLoaded {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshConnectors { force_refetch } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchConnectorsList {", [
    ("cond", "if generation == self.chat_widget.connector_scope_generation() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchInstalledConnectorMentions {", [
    ("cond", "if generation == self.chat_widget.connector_scope_generation() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginInstallAuthAdvance { refresh_connectors } => {", [
    ("cond", "if refresh_connectors {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginInstallAuthAbandon => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CheckPlugins { thread_id, request_id } => {", [
    ("text", "tui-plugins-{thread_id}");
    ("effect", "self.chat_widget.event_sender().send_when_ready(async move {");
    ("effect", "let enabled = rx.await");
    ("text", "Plugin check was interrupted");
    ("effect", "AppEvent::PluginsChecked { request_id, enabled }");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginsChecked { request_id, enabled } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchPluginsList { cwd } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchHooksList { target } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenMarketplaceAddPrompt => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenMarketplaceAddLoading { source } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenMarketplaceRemoveConfirm {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenMarketplaceRemoveLoading {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenMarketplaceUpgradeLoading { marketplace_name } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenPluginDetailLoading {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenPluginInstallLoading {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenPluginUninstallLoading {", [
    ("effect", "AppEvent::PluginsLoaded { generation, .. }");
    ("effect", "| AppEvent::PluginMentionsLoaded { generation, .. }");
    ("effect", "| AppEvent::PluginRemoteSectionsLoaded { generation, .. }");
    ("cond", "if generation != self.chat_widget.plugin_account_generation => {}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginsLoaded { cwd, result, .. } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenPluginsList { cwd, response } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginRemoteSectionsLoaded {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::HooksLoaded { target, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchMarketplaceAdd { cwd, source } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchMarketplaceUpgrade {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::MarketplaceAddLoaded {", [
    ("cond", "if add_succeeded {");
    ("cond", "if add_succeeded && self.chat_widget.config_ref().cwd.as_path() == cwd.as_path() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::MarketplaceUpgradeLoaded { owner, cwd, result } => {", [
    ("cond", "if marketplace_contents_changed {");
    ("cond", "if self.chat_widget.config_ref().cwd.as_path() == cwd.as_path() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchMarketplaceRemove {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::MarketplaceRemoveLoaded {", [
    ("cond", "if remove_succeeded {");
    ("cond", "if remove_succeeded && self.chat_widget.config_ref().cwd.as_path() == cwd.as_path()");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchPluginDetail { cwd, params } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginDetailLoaded { cwd, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchPluginInstall {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchPluginUninstall {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SetPluginEnabled {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginInstallLoaded {", [
    ("cond", "if install_succeeded {");
    ("cond", "if install_succeeded && self.chat_widget.config_ref().cwd.as_path() == cwd.as_path()");
    ("cond", "if should_refresh_plugin_detail {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfigToggleSaved(saved) => self.finish_config_toggle(saved),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchMcpInventory { detail, thread_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchMcpServerNames { request_id, environment_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::McpServerNamesLoaded { request_id, names } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::StartMcpLogin { name, environment_id, thread_id } => {", [
    ("cond", "if self.pending_mcp_login_start.is_some() {");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "MCP sign-in is starting. Wait for it to finish before trying again.");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("text", "mcp-login-{}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::McpInventoryLoaded {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SideReplaySkillsLoaded { request_id, thread_id, cwd, result } => {", [
    ("cond", "if app_server.pending_side_skills_refresh == Some(request_id) {");
    ("cond", "if !self.awaiting_side_replay(tui)");
    ("text", "failed to refresh skills");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudAccountLoginChecked { backend, check_id, current } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudAccountAccessLost { backend } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudAccountSkillsLoaded { backend, request_id, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SkillsListLoaded { result, .. } => {", [
    ("text", "failed to load skills on startup");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FileSearchResult { query, matches } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TaskSearchResult {", [
    ("cond", "if self.active_thread_id() == Some(thread_id)");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshRateLimits { origin } => {", [
    ("cond", "if origin != RateLimitRefreshOrigin::Recovery");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RestoreBackgroundTerminals(thread_id) => {", [
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id) {");
    ("effect", "self.chat_widget.event_sender().send_when_ready(async move {");
    ("effect", "let terminals = server.list_background_terminals(thread_id).await.unwrap_or_default();");
    ("effect", "AppEvent::BackgroundTerminalsLoaded { request_id, terminals }");
  ]);
  ("app/event_dispatch.rs", "AppEvent::BackgroundTerminalsLoaded { request_id, terminals } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshThreadUsage {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshStatusLineWorkspaceHeadline { request_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SendAddCreditsNudgeEmail { credit_type } => {", [
    ("cond", "if let Some(request_id) = self");
  ]);
  ("app/event_dispatch.rs", "AppEvent::AddCreditsNudgeEmailFinished { request_id, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAnalytics { .. } if crate::analytics::member_usage_hidden() => {", [
    ("effect", "self.chat_widget.add_error_message(\"Usage analytics are unavailable.\".into());");
    ("text", "Usage analytics are unavailable.");
    ("effect", "AppEvent::OpenAnalytics { .. }");
    ("cond", "if app_server.uses_remote_workspace() || !self.chat_widget.has_local_app_server =>");
    ("effect", "self.chat_widget.add_error_message(\"Analytics is only available with a local app server.\".into());");
    ("text", "Analytics is only available with a local app server.");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAnalytics { view: summary_view } => {", [
    ("cond", "if summary_view.is_some() {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRateLimitResetCredits => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRateLimitResetConfirmation {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConsumeRateLimitResetCredit {", [
    ("cond", "if let Some(request_id) = self");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RateLimitResetCreditConsumed {", [
    ("cond", "if let Err(err) = &result {");
    ("text", "account/rateLimitResetCredit/consume failed during TUI request: {err}");
    ("cond", "if self.chat_widget.finish_rate_limit_reset_consume(");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ThreadUsageLoaded {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::AgentsOverviewUsageLoaded { thread_id, request_id, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CommitPendingUsageOutput => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CommitPendingUsageOutputAfterStreamShutdown => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConnectorsLoaded {", [
    ("cond", "if thread_id == self.current_displayed_thread_id()");
  ]);
  ("app/event_dispatch.rs", "AppEvent::InstalledConnectorMentionsLoaded {", [
    ("cond", "if thread_id == self.current_displayed_thread_id()");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ScopedModelPicker { .. } | AppEvent::AstraSelectedFromModelPicker { .. } => unreachable!(\"picker event unwrapped\"),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::BackgroundVoiceError { thread_id, message } => {", [
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id) {");
    ("effect", "self.chat_widget.add_error_message(message);");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeConversationStateChanged => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ResetRemovedVoice(key, thread_id, revoked, ready) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeSleepStopTimeout { thread_id, attempt_id } => {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeSessionLockStopped { thread_id } => {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeWebrtcOfferCreated {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudRealtimeAttached {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id)");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudRealtimeStopFailed { thread_id, attempt_id, error } => {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id)");
    ("cond", "if !self.recover_voice_transport_error(thread_id, &error)");
    ("text", "Voice conversation failed: {error:#}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeWebrtcConnected {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SettingsSelectionClosed => {", [
    ("text", "windows");
    ("text", "windows");
    ("cond", "if self.chat_widget.no_modal_or_popup_active()");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionSettled);");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SettingsSelectionSettled => {", [
    ("cond", "if !self.chat_widget.permission_popup_pending");
    ("cond", "if turn_permissions_overrides(permissions_override, config.cwd.as_path())");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchPermissionProfiles { request_id, thread_cwd } => {", [
    ("cond", "if self.chat_widget.permission_popup_request_is_current(request_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PermissionProfilesLoaded { request_id, result } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SyncModelCatalog => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchModels { request_id } => {", [
    ("cond", "if self.chat_widget.model_popup_request_is_current(request_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ModelsLoaded { request_id, result: Ok(models) }", [
    ("cond", "if self.chat_widget.model_popup_request_is_current(request_id)");
    ("effect", "self.chat_widget.event_sender().send_when_ready(async move {");
    ("effect", "AppEvent::ApiKeyCompatModelsLoaded { request_id, result: Ok(checked.await) }");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenReasoningPopup { model } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAdvancedReasoningPopup { model } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAllModelsPopup => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenFullAccessConfirmation {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenFeedbackNote {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenFeedbackConsent { category, share } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SubmitFeedback {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::CloudFeedbackReady(key, cell) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenWindowsSandboxEnablePrompt {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenWindowsSandboxFallbackPrompt {", [
    ("text", "windows");
    ("text", "codex.windows_sandbox.fallback_prompt_shown");
    ("cond", "if let Some(started_at) = self.windows_sandbox.setup_started_at.take() {");
    ("text", "codex.windows_sandbox.elevated_setup_duration_ms");
    ("text", "result");
    ("text", "failure");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenQuickDialEditor { target, dial } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenQuickDialSavePicker(dial) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfirmQuickDial { slot, dial } => self.chat_widget.confirm_quick_dial(slot, dial),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RecallQuickDial { slot, thread_id } => {", [
    ("cond", "if self.chat_widget.thread_id() == thread_id {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CyberModelAutoReviewNotice => {", [
    ("text", "Cyber models default to \\\"Approve for me\\\" for safety reasons.");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginUninstallLoaded {", [
    ("cond", "if uninstall_succeeded {");
    ("cond", "if uninstall_succeeded");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshCloudSkillPicker => {", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshCloudPluginPicker => {", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshPluginMentions => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::PluginMentionsLoaded { mut result, .. } => {", [
    ("cond", "if !self.config.features.enabled(Feature::Plugins) {");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenCloudPluginDetail { thread_id, plugin_id } => {", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenCloudPluginsList { thread_id } => {", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRealtimeSoundDevices => self.chat_widget.open_realtime_sound_devices(),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRealtimeVoices | AppEvent::PersistRealtimeVoiceSelection { .. }", [
    ("cond", "if self.voice_settings_pending =>");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Voice settings request in progress.");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRealtimeVoices => self.load_realtime_voices(app_server),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeVoicesLoaded { origin, result } => {", [
    ("cond", "if origin == self.active_thread_id() {");
    ("cond", "match result {");
    ("text", "failed to read voice settings");
    ("effect", "self.chat_widget.add_error_message(\"Failed to read voice settings\".to_owned());");
    ("text", "Failed to read voice settings");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRealtimeDevicePicker { kind } => self.list_realtime_devices(kind),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenRealtimeInputChannels { device } => self.chat_widget.open_realtime_input_channels(device),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeDevicesListed { origin, kind, result } => {", [
    ("cond", "if origin == self.active_thread_id() {");
    ("cond", "match result {");
    ("effect", "Err(error) => self.chat_widget.add_error_message(error),");
  ]);
  ("app/event_dispatch.rs", "AppEvent::PersistRealtimeVoiceSelection { voice } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RealtimeVoiceSaved { origin, result } => {", [
    ("cond", "if origin == self.active_thread_id() {");
    ("cond", "match result {");
    ("effect", "Ok(name) => self.chat_widget.add_info_message(");
    ("text", "Voice set to {name}.");
    ("text", "failed to save voice");
    ("effect", "self.chat_widget.add_error_message(\"Failed to save voice\".to_owned());");
    ("text", "Failed to save voice");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ToggleCloudServiceTier { thread_id, tier } => {", [
    ("cond", "if self.active_thread_id() == Some(thread_id)");
    ("cond", "if !self.chat_widget.current_model_service_tier_commands().iter()");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "The selected Cloud model does not support that speed.");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "match app_server.toggle_cloud_service_tier(thread_id, current, tier) {");
    ("text", "standard");
    ("text", "priority");
    ("text", "fast");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Selected {label} speed for the next new turn in this conversation");
    ("effect", "None => self.chat_widget.add_error_message(");
    ("text", "The Cloud account changed. Reopen the conversation before choosing a speed.");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FetchExperimentalFeatures { thread_id, response_tx } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SaveExperimentalFeatures { thread_id, updates, response_tx } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::UpdateRateLimitSwitchPromptHidden(hidden) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::Dot(_) => unreachable!(\"Dot events have a separate dispatch path\"),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAgentsOverview => self.open_agents_overview(app_server),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::GuardAgentsTaskKey(key) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenAgentsOverviewFromKey(key) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SearchAgentsOverview(id, limit) => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::AgentsOverviewSearchPage { id, backend_id, rows, cursor, ok } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ShowMoreAgentsOverview => self.show_more_agents_overview(app_server),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RefreshViewedThread { backend_id, thread_id, revision } => {", [
    ("cond", "if app_server.backend_id() == backend_id {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::AgentsOverviewGroupsUpdated => self.repaint_agents_overview(),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::AgentsOverviewThreadsLoaded { request_id, result } => {", [
    ("effect", "AppEvent::SelectAgentsOverviewThread { thread_id }");
    ("cond", "if self.threads.overview.blocks_open(&thread_id) => {}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::ForkAgentsOverviewThreadReady { .. } => unreachable!(\"normalized above\"),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RenameAgentsOverviewThread { thread_id, name } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ToggleAgentsOverviewPin { thread_id, pinned, target } => {", [
    ("effect", "cloud.preview_login_is_current().await");
  ]);
  ("app/event_dispatch.rs", "AppEvent::AgentsOverviewPinToggled {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ThreadTitleStarted {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::GeneratedThreadTitle {", [
    ("cond", "if let Some(temporary_thread_id) = temporary_thread_id {");
    ("cond", "if cancellation.is_cancelled() {");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if let ThreadTitleDestination::RenameSuggestion { request_id } = destination {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::HideAgentsOverviewThread { thread_id } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ConfirmAgentsOverviewAction { thread_id, action } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::DiscoverSidebarAgents(root) => {", [
    ("cond", "if self.task_root == Some(root) && app_server.backend_id() == root.backend_id && !self.reconnect.offline {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SavedChatReleased { target, request } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenSidebarDocument { fallback_for, backend_id, source, focused_thread, link } => {", [
    ("cond", "if app_server.backend_id() == backend_id");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenModelSidebarDocument { backend, thread_id, document } => {", [
    ("cond", "if pending.len() == MAX_PENDING_PER_THREAD {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SidebarDocumentLoaded { backend_id, parent, tab, request, local_file, result } => {", [
    ("cond", "if model_load {");
    ("cond", "if let Some(doc) = self.threads.sidebars.get_mut(&Some(parent)).and_then(|pane| pane.documents.get_mut(&tab))");
    ("cond", "if snapshot || doc.watch.as_ref().is_some_and(|watch| watch.request == request) {");
    ("cond", "if doc.is_cloud_file()");
  ]);
  ("app/event_dispatch.rs", "AppEvent::SidebarFilesLoaded { backend_id, parent, request, page } => {", [
    ("cond", "if backend_id == app_server.backend_id()");
    ("cond", "return Ok(Dispatch::Done(AppRunControl::Continue));");
    ("cond", "if let Some(page) = page {");
    ("cond", "if files.apply_page(page) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenSkillsList => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenManageSkillsPopup => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SetHookEnabled { key, enabled } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TrustHook { key, current_hash } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TrustHooks { updates } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::HookTrusted { result } => {", [
    ("cond", "if let Err(err) = result {");
    ("effect", "self.chat_widget.add_error_message(err);");
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenReviewCustomPrompt => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SubmitUserMessageWithMode {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::ManageSkillsClosed => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::FullScreenUserVerificationRequest(request) => {", [
    ("text", "U S E R  V E R I F I C A T I O N");
  ]);
  ("app/event_dispatch.rs", "AppEvent::FullScreenApprovalRequest(request) => match request {", [
    ("text", "P A T C H");
    ("text", "E X E C");
    ("cond", "if let Some(environment_id) = request.environment_id {");
    ("text", "Environment: ");
    ("cond", "if let Some(reason) = request.reason {");
    ("text", "Reason: ");
    ("cond", "if let Some(rule_line) =");
    ("text", "Permission rule: ");
    ("text", "P E R M I S S I O N S");
    ("text", "Server: ");
    ("text", "E L I C I T A T I O N");
  ]);
  ("app/event_dispatch.rs", "AppEvent::StatusLineBranchUpdated { cwd, branch } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::StatusLineGitSummaryUpdated { task, summary } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result } => {", [
    ("cond", "if self");
  ]);
  ("app/event_dispatch.rs", "AppEvent::StatusLineSetupCancelled => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TerminalTitleSetupPreview { items } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::TerminalTitleSetupCancelled => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::Provider(event) => super::provider::handle(self, tui, app_server, event),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenConfigEditor(handoff) => {", [
    ("cond", "if let Err(err) = tui.discard_pending_input_before_interactive_screen() {");
    ("text", "failed to discard input before opening config editor");
    ("text", "Failed to open setting because terminal input could not be cleared: {err}");
  ]);
  ("app/event_dispatch.rs", "AppEvent::TestConfigNotification => self.schedule_config_notification_test(),", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SendConfigTestNotification { generation } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::SyntaxThemePreviewed => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenKeymapActionMenu { context, action } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenKeymapReplaceBindingMenu { context, action } => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenKeymapCapture {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::OpenKeymapDebug => {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::GenerateRecap { thread_id } => {", [
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id) {");
  ]);
  ("app/event_dispatch.rs", "AppEvent::CheckRecap { thread_id } => {", [
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id)");
  ]);
  ("app/event_dispatch.rs", "AppEvent::RecapStarted {", [
  ]);
  ("app/event_dispatch.rs", "AppEvent::RecapGenerated {", [
    ("cond", "if let Some(cell) = self.handle_generated_recap(");
    ("effect", "AppEvent::OpenDaemonMenu");
    ("effect", "| AppEvent::ConfirmDaemonUpdate(..)");
    ("effect", "| AppEvent::RunDaemonUpdate(..)");
    ("effect", "| AppEvent::UserVerificationApproved { .. }");
    ("effect", "| AppEvent::UserVerificationFinished { .. }");
    ("effect", "| AppEvent::ContinueMisalignment(..)");
    ("effect", "| AppEvent::ChooseNewSessionCheckout { .. }");
    ("effect", "| AppEvent::NewSession { .. }");
    ("effect", "| AppEvent::NewSessionInCurrentWorktree { .. }");
    ("effect", "| AppEvent::ContinueProviderChat { .. }");
    ("effect", "| AppEvent::StartupThreadStarted { .. }");
    ("effect", "| AppEvent::ChooseStatuslineProvider { .. }");
    ("effect", "| AppEvent::CreateCustomStatusline { .. }");
    ("effect", "| AppEvent::StatuslineRead(..)");
    ("effect", "| AppEvent::OlderThreadHistoryLoaded { .. }");
    ("effect", "| AppEvent::OpenWarnings");
    ("effect", "| AppEvent::ExportTranscript { .. }");
    ("effect", "| AppEvent::ClearUi { .. }");
    ("effect", "| AppEvent::ImplementPlanInFreshSession { .. }");
    ("effect", "| AppEvent::OpenExternalAgentConfigMigration");
    ("effect", "| AppEvent::ResumeUnarchivedThread(..)");
    ("effect", "| AppEvent::ResumeSessionByIdOrName(..)");
    ("effect", "| AppEvent::ArchiveCurrentThread");
    ("effect", "| AppEvent::RequestSideArchive(..)");
    ("effect", "| AppEvent::ArchiveSideThread { .. }");
    ("effect", "| AppEvent::ArchiveFinished { .. }");
    ("effect", "| AppEvent::DeleteCurrentThread");
    ("effect", "| AppEvent::ForkCurrentSession { .. }");
    ("effect", "| AppEvent::RevertSessionForPromptEdit { .. }");
    ("effect", "| AppEvent::ThreadReplayFinished(..)");
    ("effect", "| AppEvent::FocusParentAfterAgentReplay { .. }");
    ("effect", "| AppEvent::Exit(..)");
    ("effect", "| AppEvent::ConfirmedEmbeddedExit(..)");
    ("effect", "| AppEvent::RunningTaskExit { .. }");
    ("effect", "| AppEvent::Logout");
    ("effect", "| AppEvent::CodexOp(..)");
    ("effect", "| AppEvent::RetrySafetyBufferedTurn { .. }");
    ("effect", "| AppEvent::ContinueSafetyRecourse { .. }");
    ("effect", "| AppEvent::SyncThreadGitBranch { .. }");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenDaemonMenu => {", [
    ("effect", "codex_app_server_daemon::ensure_updates_allowed().await.err().map(|error| error.to_string())");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ConfirmDaemonUpdate(source) => {", [
    ("cond", "match codex_app_server_daemon::ensure_updates_allowed().await {");
    ("effect", "Err(error) => self.chat_widget.add_error_message(error.to_string()),");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RunDaemonUpdate(source) => {", [
    ("cond", "if let Err(error) = codex_app_server_daemon::ensure_updates_allowed().await {");
    ("effect", "self.chat_widget.add_error_message(error.to_string());");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "return Ok(self.handle_exit_mode(app_server, ExitMode::Immediate).await);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UserVerificationApproved { prompt_cancelled, thread_id, server_name, request_id } => {", [
    ("cond", "if !prompt_cancelled.is_cancelled() {");
    ("effect", "Box::pin(self.start_user_verification(app_server, thread_id, server_name, request_id, prompt_cancelled)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UserVerificationFinished { prompt_cancelled, backend_id: _, thread_id, server_name, request_id, attempt_id, result } => {", [
    ("cond", "if !prompt_cancelled.is_cancelled() {");
    ("effect", "Box::pin(self.finish_user_verification(app_server, thread_id, server_name, request_id, attempt_id, result)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ContinueMisalignment(review) => {", [
    ("effect", "self.continue_misalignment(app_server, review).await;");
    ("effect", "AppEvent::ChooseNewSessionCheckout { name }");
    ("effect", "| AppEvent::NewSession { name }");
    ("effect", "| AppEvent::NewSessionInCurrentWorktree { name } => {");
    ("effect", ".await;");
    ("cond", "if self.chat_widget.has_misalignment_policy_violation() {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ContinueProviderChat { thread_id } => {", [
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id)");
    ("text", "our previous conversation");
    ("text", "“{name}”");
    ("text", "Read {name} and let’s continue where we left off.\\n\\nSaved conversation: {}");
    ("effect", ".await;");
    ("cond", "if self");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StartupThreadStarted { result, cloud_environment, .. } => {", [
    ("effect", "self.handle_startup_thread_started(app_server, result).await?;");
    ("cond", "if let Some(thread_id) = thread_id");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ChooseStatuslineProvider { scan, id, key } => self.choose_statusline_provider(scan, id, key, app_server).await,", [
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::CreateCustomStatusline { backend, thread_id, key } => {", [
    ("cond", "if app_server.thread_params_mode() != crate::ThreadParamsMode::Cloud");
    ("effect", "crate::boxed_future!(self.start_statusline_authoring(tui, app_server)).await;");
    ("cond", "if self.current_displayed_thread_id() != thread_id {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StatuslineRead(event) => {", [
    ("effect", "self.thread_views.current_mut().chat_widget.handle_statusline_read(event, app_server, &self.statusline_metrics).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OlderThreadHistoryLoaded { key, cursor, result } => {", [
    ("cond", "if key.backend_id != app_server.backend_id() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if let Err(err) = self");
    ("effect", ".await");
    ("text", "failed to load older transcript history");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenWarnings => self.open_warnings(),", [
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ExportTranscript { destination, loaded_only } => {", [
    ("cond", "if let Err(error) = self.export_transcript(tui, app_server, destination, loaded_only).await {");
    ("text", "Export failed: {error}");
    ("cond", "if self.chat_widget.no_modal_or_popup_active() {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ClearUi { name } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ImplementPlanInFreshSession { plan } => {", [
    ("effect", "crate::boxed_future!(self.implement_plan_in_fresh_session(tui, app_server, plan)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenExternalAgentConfigMigration => {", [
    ("cond", "match crate::external_agent_config_migration::flow::handle_external_agent_config_migration_prompt(");
    ("effect", ".await");
    ("effect", "self.chat_widget.add_info_message(");
    ("cond", "return Err(err.into());");
    ("effect", "self.chat_widget.add_error_message(error_message);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ResumeUnarchivedThread(thread_id) => {", [
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id)");
    ("effect", "archived_thread::resume_after_unarchive(self, tui, app_server, thread_id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ResumeSessionByIdOrName(id_or_name) => {", [
    ("cond", "match crate::lookup_session_target_with_app_server(");
    ("effect", ".await");
    ("cond", "return self");
    ("effect", ".await;");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "No saved chat found matching '{id_or_name}'.");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Run /resume without an ID and select the Cloud chat from the picker.");
    ("cond", "if !self.recover_transport_error(&err) {");
    ("effect", "self.chat_widget.add_error_message(err.to_string());");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ArchiveCurrentThread => {", [
    ("cond", "return self.archive_current_thread(tui, app_server).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RequestSideArchive(target) => {", [
    ("effect", "sidebar_close::confirm_archive(self, target).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ArchiveSideThread { thread_id, key } => {", [
    ("cond", "if self.current_displayed_thread_id() == Some(thread_id) {");
    ("cond", "if let Err(err) = crate::boxed_future!(sidebar_close::execute(self, tui, app_server, thread_id, sidebar_close::Action::Archive)).await");
    ("effect", "self.chat_widget.add_error_message(err.to_string());");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ArchiveFinished { backend_id, thread_id, result, mut overview } => {", [
    ("cond", "if let Some(mut archive) = self.threads.overview.pending_archives.remove(&key) {");
    ("cond", "if let Some(target) = archive.resume {");
    ("effect", "self.app_event_tx.send(AppEvent::ResumeBackendSession(target));");
    ("cond", "if result.is_ok() {");
    ("cond", "if let Some(removal) = &overview && removal.removes_subtree {");
    ("cond", "if let Some(removal) = &mut overview {");
    ("cond", "if backend_id == app_server.backend_id() && removal.detached.is_some() && !removal.removes_subtree {");
    ("effect", "self.capture_session_inputs().await;");
    ("cond", "for thread_id in archive.targets {");
    ("cond", "if overview.is_some() {");
    ("effect", "self.discard_thread_local_state(thread_id).await;");
    ("cond", "if let Some(mut removal) = overview {");
    ("cond", "if result.is_err() && removal.removes_subtree && let Some(id) = removal.detached {");
    ("text", "{thread_id}: {error}");
    ("effect", "self.finish_overview_removal(tui, app_server, backend_id, removal, result).await?;");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if let Err(error) = result {");
    ("text", "Failed to archive thread {thread_id}: {error}");
    ("cond", "if !self.reconnect.offline && (backend_id == app_server.backend_id() || archive.restored.contains(&thread_id)) {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::DeleteCurrentThread => {", [
    ("cond", "return self.delete_current_thread(tui, app_server).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ForkCurrentSession { name } => {", [
    ("text", "agents_overview_shortcut");
    ("text", "locked_thread_shortcut");
    ("text", "slash_command");
    ("text", "codex.thread.fork");
    ("text", "source");
    ("text", "/fork");
    ("cond", "if let Some(thread_id) = self.chat_widget.thread_id() {");
    ("cond", "if self.threads.pending_server_profiles.contains_key(&thread_id) {");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Wait for permissions to update before forking.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "forking the thread");
    ("effect", ".await;");
    ("effect", "let Some(fork) = cloud_switch_wait::wait_for_fork(self, tui, fork).await else {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "match self.accept_primary_session(app_server, fork).await {");
    ("effect", "let handoff = async { Ok::<_, std::convert::Infallible>(rename.await) };");
    ("effect", "let Some(Ok(result)) = cloud_switch_wait::wait_for_fork(self, tui, handoff).await else {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "match result {");
    ("text", "Failed to name the forked session: {err}");
    ("cond", "match self");
    ("effect", ".await");
    ("cond", "if selected_profile.is_some() {");
    ("cond", "if let Some(draft) = draft {");
    ("cond", "if from_agents_overview && self.agents_overview.workspace.is_open() {");
    ("cond", "if let Some(err) = name_error {");
    ("effect", "self.chat_widget.add_error_message(err);");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Fork created. You can continue here.");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to attach to forked app-server thread: {err}");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to fork current session through the app server: {err}");
    ("cond", "if from_locked_thread || from_agents_overview {");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "A thread must contain at least one turn before it can be forked.");
    ("cond", "if !from_agents_overview {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RevertSessionForPromptEdit {", [
    ("cond", "if self.chat_widget.thread_id() != Some(thread_id) {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.app_server_target.uses_remote_workspace()");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "This remote prompt contains local image paths or command syntax that cannot be restored safely. Write a new message and reattach any images.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.threads.pending_server_profiles.contains_key(&thread_id) {");
    ("effect", "self.chat_widget.add_error_message(");
    ("text", "Wait for permissions to update before editing this prompt.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "the selected prompt is no longer visible");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "the selected thread is no longer available");
    ("effect", "let store = channel.store.lock().await;");
    ("effect", "let mut thread = app_server.thread_read(thread_id, /*include_turns*/ false).await?;");
    ("effect", ").await?;");
    ("cond", "if thread.turns.last().map(|turn| &turn.id) != latest_turn_id.as_ref() {");
    ("text", "thread history changed; reload the session before editing this prompt");
    ("effect", "}.await;");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", "let reverted = match app_server.revert_thread(thread_id, before_turn_id).await {");
    ("cond", "if matches!(&err, codex_app_server_client::TypedRequestError::Server { source, .. }");
    ("cond", "if matches!(source.code, -32602..=-32600)) {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "return Err(color_eyre::Report::new(err).wrap_err(\"prompt edit could not be confirmed; resume this session to reload its history\"));");
    ("text", "prompt edit could not be confirmed; resume this session to reload its history");
    ("cond", "while let Some(event) = app_server.next_event().await {");
    ("cond", "if matches!(notification.as_ref(), ServerNotification::ThreadReverted(notification)");
    ("cond", "if notification.thread_id == thread_id.to_string())");
    ("effect", "self.handle_backend_event(app_server, event).await;");
    ("cond", "if is_reverted {");
    ("cond", "return Ok(());");
    ("text", "app-server disconnected");
    ("effect", "}).await");
    ("text", "history was reverted, but refreshing the session timed out; resume this session to reload it");
    ("effect", "app_server.refresh_reverted_history(thread_id, &reverted, &mut retained_turns).await");
    ("text", "history was reverted, but refreshing retained items failed; resume this session to reload it");
    ("cond", "if let Some(channel) = self.threads.thread_event_channels.get_mut(&thread_id) {");
    ("cond", "for event in channel.pending_events.drain(..) {");
    ("cond", "if let ThreadBufferedEvent::Notification(notification) = event {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ThreadReplayFinished(id) => {", [
    ("cond", "if finished_current_replay {");
    ("cond", "if finished_current_replay && let Some(before_replay) = self.before_replay.take()");
    ("effect", "Some(channel) => channel.store.lock().await.replay_may_have_output,");
    ("cond", "if self.transcript_view.history == TranscriptHistoryState::LoadingOlder");
    ("cond", "if finished_current_replay && self.chooser_focus().is_some()");
    ("effect", "self.refresh_sidebar_files(app_server, id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::FocusParentAfterAgentReplay { parent, agent } => {", [
    ("cond", "if self.pending_thread_switch_resets == 0 && self.displayed_docked_agent() == Some((parent, agent)) {");
    ("effect", "Box::pin(self.select_agent_thread(tui, app_server, parent)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::Exit(mode)", [
    ("cond", "if matches!(self.app_server_target, AppServerTarget::Embedded)");
    ("effect", "}) || self.running_side_thread_id().await.is_some()) =>");
    ("text", "Quit and stop running sessions?");
    ("text", "Quitting this TUI will stop its running sessions.");
    ("text", "Stay in Codex");
    ("text", "Stop sessions and quit");
    ("effect", "tx.send(AppEvent::ConfirmedEmbeddedExit(mode))");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::Exit(mode) | AppEvent::ConfirmedEmbeddedExit(mode) => {", [
    ("cond", "if matches!(mode, ExitMode::ShutdownFirst | ExitMode::ShutdownAfterInterrupt) {");
    ("cond", "return Ok(self.handle_exit_mode(app_server, mode).await);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RunningTaskExit { action, thread_id } => match action {", [
    ("cond", "return Ok(self.handle_exit_mode(app_server, ExitMode::Immediate).await);");
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id)");
    ("effect", "&& self.chat_widget.submit_op(AppCommand::interrupt())");
    ("effect", "&AppCommand::interrupt(),");
    ("effect", ".await");
    ("effect", ".add_error_message(format!(\"Failed to interrupt task: {error}\"));");
    ("text", "Failed to interrupt task: {error}");
    ("cond", "if self.chat_widget.thread_id() == Some(thread_id)");
    ("effect", ".await");
    ("effect", ".add_error_message(format!(\"Failed to pause task goal: {error}\"));");
    ("text", "Failed to pause task goal: {error}");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", ".await");
    ("cond", "match app_server.turn_interrupt(thread_id, turn_id).await {");
    ("effect", ".send(AppEvent::Exit(ExitMode::ShutdownAfterInterrupt));");
    ("effect", ".add_error_message(format!(\"Failed to interrupt task: {error}\"));");
    ("text", "Failed to interrupt task: {error}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::Logout => match app_server.logout_account().await {", [
    ("cond", "return Ok(self");
    ("effect", ".await);");
    ("text", "failed to logout: {err}");
    ("effect", ".add_error_message(format!(\"Logout failed: {err}\"));");
    ("text", "Logout failed: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::CodexOp(mut op) => {", [
    ("cond", "if let AppCommand::OverrideTurnContext {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self.active_thread_id() == self.chat_widget.thread_id() {");
    ("cond", "if matches!(&op, AppCommand::UserTurn { .. })");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", "let is_user_turn = matches!(&op, AppCommand::UserTurn { .. });");
    ("effect", "let is_realtime_stop = matches!(&op, AppCommand::RealtimeConversationStop { .. });");
    ("effect", "AppCommand::RealtimeConversationSpeech { delivery_id, .. } => {");
    ("cond", "if is_user_turn {");
    ("cond", "if self.transcript_reflow.has_pending_reflow() {");
    ("effect", "handle.wait_for_skill_download(&thread).await;");
    ("effect", ").await;");
    ("effect", "let result = submit.await;");
    ("cond", "if self.active_turn_id_for_thread(thread_id).await.is_some() {");
    ("effect", "Box::pin(self.submit_active_thread_op(app_server, AppCommand::Interrupt)).await?;");
    ("effect", "Box::pin(self.submit_active_thread_op(app_server, op)).await");
    ("cond", "if let Err(err) = result {");
    ("cond", "if let Some(delivery_id) = realtime_speech_delivery_id {");
    ("cond", "if is_realtime_stop && chat_widget.thread_id() == voice_thread {");
    ("cond", "if (voice_thread.is_none() || app_server.backend_id() == self.selected_backend_id())");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if unsupported_permissions {");
    ("cond", "if method == \"turn/start\"");
    ("text", "turn/start");
    ("text", "Failed to start turn: {err:#}");
    ("cond", "if voice_thread.is_some() {");
    ("text", "Voice conversation failed: {err:#}");
    ("cond", "if is_realtime_stop {");
    ("cond", "if chat_widget.thread_id() == voice_thread {");
    ("text", "realtime conversation request failed");
    ("text", "failed to start turn through app server");
    ("cond", "return Err(err);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RetrySafetyBufferedTurn {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ContinueSafetyRecourse {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SyncThreadGitBranch {", [
    ("cond", "if let Err(err) = app_server");
    ("effect", ".await");
    ("text", "failed to sync thread git branch from directive: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SubmitThreadOp { thread_id, op } => {", [
    ("effect", "self.submit_thread_op(app_server, thread_id, op).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ThreadHistoryEntryResponse { thread_id, event } => {", [
    ("effect", ".await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenDiff { thread_id, cwd } => {", [
    ("cond", "if thread_id == self.chat_widget.thread_id() && &cwd == self.chat_widget.session_cwd() {");
    ("effect", "Box::pin(self.open_diff(tui, app_server, thread_id, cwd)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SidebarDiffLoaded { request, text } => {", [
    ("effect", "self.finish_sidebar_diff(tui, app_server.backend_id(), request, text).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PetDisabled => {", [
    ("effect", "self.handle_pet_disabled(tui).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PetSelectionLoaded {", [
    ("cond", "return self");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::McpLoginStarted { request_id, result } => {", [
    ("cond", "if let Some(pending) = self");
    ("cond", "match result {");
    ("cond", "if let Some(login_id) = response.login_id.as_ref() {");
    ("cond", "if !completed {");
    ("effect", ").await?;");
    ("cond", "for completion in pending.completions {");
    ("cond", "if let Some(login_id) = &completion.login_id");
    ("cond", "continue;");
    ("cond", "if let Some(thread_id) = completion.thread_id.as_deref()");
    ("effect", ").await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StartFileSearch(query) => {", [
    ("cond", "if let Some(thread_id) = self.active_thread_id()");
    ("effect", ".await");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Embedded");
    ("effect", "app_server.task_search.spawn(");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ApplyBackendBannerFallback { thread_id } => {", [
    ("cond", "if self.active_thread_id() == Some(thread_id)");
    ("effect", "self.apply_backend_banner_fallback(app_server).await;");
    ("cond", "if !self.rate_limit_refresh_state.has_pending_recovery() {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenThreadGoalMenu { thread_id } => {", [
    ("effect", "self.open_thread_goal_menu(app_server, thread_id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenThreadGoalEditor { thread_id } => {", [
    ("effect", "self.open_thread_goal_editor(app_server, thread_id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SetThreadGoalDraft {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SetThreadGoalStatus { thread_id, status } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ClearThreadGoal { thread_id } => {", [
    ("effect", "self.clear_thread_goal(app_server, thread_id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RateLimitsLoaded {", [
    ("cond", "if target_matches && authoritative {");
    ("cond", "match result {");
    ("effect", "self.apply_backend_banner_fallback(app_server).await;");
    ("cond", "for snapshot in &snapshots {");
    ("cond", "match origin {");
    ("cond", "for snapshot in snapshots {");
    ("cond", "if self.chat_widget.finish_rate_limit_reset_hint_refresh(");
    ("text", "account/rateLimits/read response did not include rateLimitResetCredits");
    ("text", "account/rateLimits/read response did not include rateLimitResetCredits");
    ("text", "account/rateLimits/read response did not include rateLimitResetCredits");
    ("text", "account/rateLimits/read response did not include rateLimitResetCredits");
    ("cond", "if apply && let RateLimitSource::Provider { thread_id, .. } = source {");
    ("cond", "if let RateLimitRefreshOrigin::StatusCommand { request_id } = origin {");
    ("text", "account/rateLimits/read failed during TUI refresh: {err}");
    ("cond", "match origin {");
    ("cond", "if (accepted || matches!(");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateReasoningEffort(effort) => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateLunaReserveReasoning { thread_id, effort } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateModel(model) => {", [
    ("cond", "if self");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if model_changed {");
    ("effect", ".await;");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ApplyModelSelection { model, effort } => {", [
    ("cond", "if app_server.thread_params_mode().settings_owner()");
    ("effect", ".await;");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::VoiceControl { thread_id, control } => {", [
    ("cond", "if thread_id == self.chat_widget.thread_id() || self.voice_owner_thread_id().is_some() {");
    ("effect", "crate::boxed_future!(self.control_voice(control)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RealtimeCallCreated { thread_id, attempt_id, result } => {", [
    ("cond", "if let Some(owner) = self.voice_widget_for_thread(thread_id)");
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud =>");
    ("effect", ".await");
    ("effect", "Some(AppEvent::CloudRealtimeAttached { thread_id, attempt_id, result })");
    ("effect", ".await;");
    ("effect", ".await");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StopRealtimeConversation { thread_id } => {", [
    ("cond", "match tokio::time::timeout(");
    ("effect", ".await");
    ("text", "failed to stop voice conversation after switching threads");
    ("text", "timed out stopping voice conversation after switching threads");
    ("effect", "AppEvent::ModelsLoaded { request_id, result }");
    ("effect", "| AppEvent::ApiKeyCompatModelsLoaded { request_id, result } => {");
    ("text", "Cloud model catalog account changed.");
    ("cond", "if !self.chat_widget.daybreak_refresh_pending");
    ("effect", "super::safety_recourse::submit_rewrite(self, app_server, fork_id, prompt).await;");
    ("cond", "if !Arc::ptr_eq(&self.model_catalog, &catalog) {");
    ("effect", "self.sync_active_thread_service_tier_to_cached_session().await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ApplyAdvancedReasoning { model, effort } => {", [
    ("cond", "if app_server.thread_params_mode().settings_owner()");
    ("effect", ".await;");
    ("cond", "if let Some(model) = sparkle_model.as_ref() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if self");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if model_changed {");
    ("effect", ".await;");
    ("effect", "self.send_thread_settings_update(app_server, params).await;");
    ("effect", ".await;");
    ("cond", "if let Some(default_effort) = default_effort.as_ref()");
    ("text", "default model and reasoning effort");
    ("effect", ".await");
    ("text", "failed to persist conversation model");
    ("effect", ".add_error_message(format!(\"Failed to save default model: {error}\"));");
    ("text", "Failed to save default model: {error}");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Model changed to {model} {effort} for this conversation");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenPlanReasoningScopePrompt { model, effort } => {", [
    ("cond", "if app_server.thread_params_mode() == crate::ThreadParamsMode::Cloud {");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ApplyPermissionShortcut { thread_id, selection } => {", [
    ("effect", "self.apply_permission_shortcut(app_server, thread_id, selection).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenFeedback => {", [
    ("effect", "let share = self.feedback_share_target(app_server).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::FeedbackSubmitted {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::LaunchExternalEditor => {", [
    ("cond", "if self.chat_widget.external_editor_state() == ExternalEditorState::Active {");
    ("effect", "self.launch_external_editor(tui).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RefreshWindowsSandbox { thread_id } => {", [
    ("text", "windows");
    ("effect", "self.refresh_windows_sandbox_for_thread(app_server, thread_id).await;");
    ("text", "windows");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::BeginWindowsSandboxElevatedSetup {", [
    ("text", "windows");
    ("effect", ".await;");
    ("text", "windows");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::BeginWindowsSandboxLegacySetup {", [
    ("text", "windows");
    ("effect", ".await;");
    ("text", "windows");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::EnableWindowsSandboxForAgentMode {", [
    ("text", "windows");
    ("text", "windows");
    ("cond", "if let Some(started_at) = self.windows_sandbox.setup_started_at.take()");
    ("text", "codex.windows_sandbox.elevated_setup_duration_ms");
    ("text", "result");
    ("text", "success");
    ("cond", "if self");
    ("effect", ".await");
    ("cond", "if let Some(selection) = profile_selection {");
    ("effect", "self.select_permission_profile(app_server, selection).await;");
    ("cond", "if inline {");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::CodexOp(");
    ("effect", "AppCommand::override_turn_context(");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::UpdateAskForApprovalPolicy(");
    ("effect", ".send(AppEvent::UpdateActivePermissionProfile(");
    ("text", "Sandbox ready");
    ("text", "Codex can now safely edit files and execute commands in your computer");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("text", "windows");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistModelSelection { model, effort } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistDaybreakSelection { thread_id, enabled } => {", [
    ("effect", "Box::pin(self.persist_daybreak_selection(app_server, thread_id, enabled)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SwitchToDaybreakModel { thread_id, model } => {", [
    ("effect", "Box::pin(self.switch_to_daybreak_model(app_server, thread_id, model)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::DisableUnavailableDaybreak { thread_id, model } => {", [
    ("cond", "if self.chat_widget.current_model() == model");
    ("effect", "&& Box::pin(self.set_thread_daybreak(app_server, thread_id, /*enabled*/ false)).await");
    ("effect", "self.chat_widget.add_info_message(");
    ("text", "Daybreak has been turned off for new turns because it is not available for {model} with your current account and server. Prior cybersecurity context in this thr");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SelectSessionModel { model, effort, service_tier } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SaveQuickDial { slot, dial } => {", [
    ("effect", "self.save_quick_dial(slot, dial).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenRealtimeSettings => {", [
    ("cond", "if crate::boxed_future!(self.ensure_voice_account()).await {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistRealtimeDevice { kind, name } => {", [
    ("effect", "self.persist_realtime_device(kind, name).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistRealtimeInputChannel { channel } => {", [
    ("effect", "self.persist_realtime_input_channel(channel).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistServiceTierSelection { service_tier } => {", [
    ("effect", ".await;");
    ("cond", "match self.persist_model_defaults(app_server.request_handle(), edits, \"default service tier\")");
    ("text", "default service tier");
    ("effect", ".await");
    ("text", "Service tier set to {service_tier}");
    ("text", "Service tier cleared");
    ("effect", "self.chat_widget.add_info_message(message, /*hint*/ None);");
    ("text", "failed to persist service tier selection");
    ("effect", "self.chat_widget.add_error_message(format!(");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateAskForApprovalPolicy(policy) => {", [
    ("cond", "if self.reject_pending_permission_change() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if !self.try_set_approval_policy_on_config(");
    ("text", "Failed to set approval policy");
    ("text", "failed to set approval policy on app config");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateActivePermissionProfile(active_permission_profile) => {", [
    ("cond", "if self.reject_pending_permission_change() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "Failed to set permission profile");
    ("text", "failed to set active permission profile on app config");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if let Err(err) = self");
    ("text", "failed to set permission profile on chat config");
    ("effect", ".add_error_message(format!(\"Failed to set permission profile: {err}\"));");
    ("text", "Failed to set permission profile: {err}");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SelectPermissionProfile(selection) => {", [
    ("effect", "self.select_permission_profile(app_server, selection).await;");
    ("cond", "if inline_selection {");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateApprovalsReviewer(policy) => {", [
    ("cond", "if self.reject_pending_permission_change() {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", ".await;");
    ("cond", "if let Err(err) = crate::config_update::write_config_batch(");
    ("text", "approvals_reviewer");
    ("effect", ".await");
    ("text", "failed to persist approvals reviewer update");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to save approvals reviewer: {}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::EnableFeatureForNewThreads(feature) => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateFeatureFlags { updates } => {", [
    ("effect", "self.update_feature_flags(app_server, updates).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdateMemorySettings {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ResetMemories => {", [
    ("effect", "self.reset_memories_with_app_server(app_server).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::UpdatePlanModeReasoningEffort(effort) => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistRateLimitSwitchPromptHidden => {", [
    ("cond", "if let Err(err) = ConfigEditsBuilder::for_config_path(self.local_settings.user_config_path.as_path())");
    ("effect", ".await");
    ("text", "failed to persist rate limit switch prompt preference");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to save rate limit reminder preference: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistPlanModeReasoningEffort(effort) => {", [
    ("text", "plan_mode_reasoning_effort");
    ("cond", "match self.persist_model_defaults(");
    ("text", "Plan mode reasoning effort");
    ("effect", ").await {");
    ("effect", "Ok(DefaultSave::SessionOnly) => self.chat_widget.add_info_message(");
    ("text", "Plan mode reasoning changed for this session only");
    ("text", "failed to persist plan mode reasoning effort");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to save Plan mode reasoning effort: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistModelMigrationPromptAcknowledged {", [
    ("cond", "if let Err(err) = ConfigEditsBuilder::for_config_path(self.local_settings.user_config_path.as_path())");
    ("effect", ".await");
    ("text", "failed to persist model migration prompt acknowledgement");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to save model migration prompt preference: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::NewAgentsOverviewSession { cwd, .. } => {", [
    ("cond", "return Box::pin(self.new_agents_overview_session(tui, app_server, cwd)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenThreadLink { thread_id } => {", [
    ("cond", "return Box::pin(thread_links::open_thread_link(self, tui, app_server, thread_id)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SelectAgentsOverviewThread { thread_id } => {", [
    ("effect", "let result = crate::boxed_future!(self.select_agents_overview_thread(tui, app_server, thread_id)).await;");
    ("cond", "match result? {");
    ("effect", "AppRunControl::Continue");
    ("cond", "if self.task_root.is_none()");
    ("effect", "AppRunControl::Continue => {");
    ("effect", "self.finish_docked_selection(tui, app_server, selection).await;");
    ("effect", "AppRunControl::Exit(reason) => return Ok(AppRunControl::Exit(reason)),");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::BackfillResumedSubagents { thread_id, backend_id } => {", [
    ("cond", "if self.task_root == Some(backend_id.thread(thread_id)) && app_server.backend_id() == backend_id {");
    ("cond", "if !crate::boxed_future!(self.backfill_loaded_subagent_threads(app_server)).await.completed {");
    ("effect", "crate::boxed_future!(self.backfill_loaded_subagent_threads(app_server)).await;");
    ("cond", "if self.startup_protected_input_boundary && self.chat_widget.has_active_modal() {");
    ("cond", "if !self.chat_widget.is_read_only_view() {");
    ("effect", "crate::boxed_future!(self.replay_agents_overview_requests(app_server, thread_id)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ForkAgentsOverviewThread { thread_id } => {", [
    ("cond", "if self.reconnect.offline {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if !self.threads.side_threads.is_empty()");
    ("text", "Close the side conversation before forking another task.");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("effect", "let control = crate::boxed_future!(self.select_agents_overview_thread(tui, app_server, thread_id)).await;");
    ("cond", "if matches!(&control, Ok(AppRunControl::Continue))");
    ("cond", "if let Some(input) = self.chat_widget.capture_thread_input_state() {");
    ("effect", "self.app_event_tx.send(AppEvent::ForkAgentsOverviewThreadReady { thread_id });");
    ("cond", "return control;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::NewAgentsOverviewWorktree { cwd, .. } => {", [
    ("effect", "Box::pin(self.new_agents_overview_worktree(tui, app_server, cwd)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::AgentsOverviewWorktreeCreated(result) => {", [
    ("cond", "match result {");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "return Box::pin(self.start_agents_overview_session(tui, app_server, Some(cwd.into()), Some((manager, checkout)), /*startup_draft*/ None)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ThreadNameSaved { key, saved } => {", [
    ("effect", "self.finish_thread_rename(app_server, key, saved).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SuggestThreadName {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RunAgentsOverviewAction { thread_id, action } => {", [
    ("effect", "cloud.preview_login_is_current().await");
    ("effect", "}).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StopAgentsOverviewThread { thread_id } => {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenAgentPicker => {", [
    ("effect", "self.open_agent_picker(app_server).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ReplayAgentApprovals(root) => {", [
    ("cond", "if app_server.backend_id() == root.backend_id && self.task_root == Some(root) {");
    ("effect", "self.replay_agents_overview_requests(app_server, root.thread_id).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::AgentPickerThreadsLoaded {", [
    ("cond", "if self.task_root == Some(root)");
    ("effect", "Box::pin(self.follow_sidebar_link(tui, app_server, sidebar_visibility::Link::Agent(link.agent))).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SelectAgentThread(thread_id) => {", [
    ("effect", ".await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StartSide {", [
    ("cond", "return crate::boxed_future!(self.handle_start_side(tui, app_server, parent_thread_id, user_message, mode)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SideCreated {", [
    ("effect", "Box::pin(self.finish_side_creation(tui, app_server, parent, request, result)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SideChatRemovalFinished { backend_id, target, request, action, result } => {", [
    ("cond", "if backend_id == app_server.backend_id()");
    ("cond", "match (action, result) {");
    ("effect", "sidebar_close::forget_archived(self, tui, app_server, target).await?;");
    ("effect", "self.discard_thread_local_state(target).await;");
    ("cond", "if action == sidebar_close::Action::Archive {");
    ("cond", "if let Some(channel) = self.threads.thread_event_channels.get_mut(&target) {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SideChatArchived { backend_id, target } => {", [
    ("cond", "if backend_id == app_server.backend_id() {");
    ("effect", "sidebar_close::forget_archived(self, tui, app_server, target).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SavedChatPrepared { target, request, result } => {", [
    ("effect", "Box::pin(self.finish_saved_chat(tui, app_server, target, request, *result)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StartQueuedSavedChat => {", [
    ("cond", "if let Some(target) = self.waiting_saved_chat()");
    ("cond", "if wanted {");
    ("effect", "Box::pin(self.open_saved_chat(tui, app_server, target)).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenSidebarAgent { backend, source, agent } => {", [
    ("cond", "if backend == app_server.backend_id()");
    ("cond", "if self.is_confirmed_sidebar_agent(root, agent) {");
    ("effect", "Box::pin(self.follow_sidebar_link(tui, app_server, sidebar_visibility::Link::Agent(agent))).await?;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SidebarDocumentResolved { backend_id, parent, source, focused_thread, request, original_path, path, target, } => {", [
    ("cond", "if requested {");
    ("cond", "if backend_id == app_server.backend_id()");
    ("cond", "match path {");
    ("effect", "Ok(path) => Box::pin(self.open_resolved_document(tui, app_server, source, original_path, path, target, focus)).await?,");
    ("cond", "if let Some(view) = self.view_for_thread_mut(source) {");
    ("effect", "view.chat_widget.add_error_message(format!(\"Could not open {original_path}: {error}\"));");
    ("text", "Could not open {original_path}: {error}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SavedSideChatsLoaded { backend_id, parent, request, result } => {", [
    ("cond", "if let Some(pane) = self.threads.sidebars.get_mut(&Some(parent))");
    ("cond", "match result {");
    ("cond", "if cycle {");
    ("effect", "self.thread_views.current_mut().chat_widget.add_error_message(format!(\"Failed to load saved side chats: {error}\"));");
    ("text", "Failed to load saved side chats: {error}");
    ("cond", "if self.sidebar_parent() == Some(parent) && self.scrollback_side_chats_enabled() {");
    ("cond", "if cycle {");
    ("effect", "Box::pin(self.advance_conversation(tui, app_server)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SetSkillEnabled { path, enabled } => {", [
    ("cond", "match crate::config_update::write_skill_enabled(");
    ("effect", ".await");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to update skill config for {path_display}: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SetAppEnabled { id, enabled } => {", [
    ("text", "enabled");
    ("text", "disabled_reason");
    ("text", "enabled");
    ("text", "disabled_reason");
    ("text", "user");
    ("cond", "match crate::config_update::write_config_batch(app_server.request_handle(), edits)");
    ("effect", ".await");
    ("effect", "self.chat_widget.add_error_message(format!(");
    ("text", "Failed to update app config for {id}: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::ResolvePermissionProfile { profile_id } => {", [
    ("cond", "if self.reject_pending_permission_change() {");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "windows");
    ("cond", "if self.chat_widget.windows_sandbox_local_server");
    ("effect", "&& !self.refresh_windows_sandbox_config(app_server).await");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("cond", "return Ok(AppRunControl::Continue);");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup => {", [
    ("cond", "if self.reject_pending_permission_change() {");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("text", "windows");
    ("cond", "if self.chat_widget.windows_sandbox_local_server");
    ("effect", "&& !self.refresh_windows_sandbox_config(app_server).await");
    ("effect", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
    ("cond", "return Ok(AppRunControl::Continue);");
    ("cond", "if app_server.uses_remote_workspace() {");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenReviewBranchPicker(cwd) => {", [
    ("effect", "self.chat_widget.show_review_branch_picker(&cwd).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::OpenReviewCommitPicker(cwd) => {", [
    ("effect", "self.chat_widget.show_review_commit_picker(&cwd).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::FullscreenTranscriptSelected { enabled } => {", [
    ("effect", "self.save_fullscreen_transcript(enabled).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::StatusLineSetup {", [
    ("effect", ".await;");
    ("cond", "match apply_result {");
    ("text", "failed to persist status line settings; keeping previous selection");
    ("text", "Failed to save status line settings: {error}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::TerminalTitleSetup { items } => {", [
    ("effect", ".await;");
    ("cond", "match apply_result {");
    ("text", "failed to persist terminal title items; keeping previous selection");
    ("text", "Failed to save terminal title items: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SaveConfigPreference(preference) => {", [
    ("effect", "self.save_config_preference(tui, preference).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SaveReasoningSummary { backend, summary } => {", [
    ("cond", "if backend == app_server.backend_id() {");
    ("effect", "self.update_reasoning_summary(app_server, Some(summary)).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::RefreshConfigReasoningSummary => {", [
    ("effect", "self.update_reasoning_summary(app_server, /*requested*/ None).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::PersistAgentsOverviewGrouping(grouping) => {", [
    ("effect", "self.persist_agents_overview_grouping(grouping).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::SyntaxThemeSelected { name } => {", [
    ("effect", ".await;");
    ("cond", "match apply_result {");
    ("cond", "if let Some(theme) = crate::render::highlight::resolve_theme_by_name(");
    ("text", "failed to persist theme selection");
    ("text", "Failed to save theme: {err}");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::KeymapCaptured {", [
    ("effect", ".await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::KeymapCleared { context, action } => {", [
    ("effect", "self.apply_keymap_clear(context, action).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "AppEvent::YearRecap(action) => {", [
    ("cond", "if !crate::uses_remote_workspace_or_environment(");
    ("cond", "if matches!(action, crate::chatwidget::year_recap::Action::Watch | crate::chatwidget::year_recap::Action::Replay)");
    ("effect", "&& (voice_active || self.running_side_thread_id().await.is_some())");
    ("text", "Stop voice mode before watching your recap from /usage.");
    ("text", "A side chat is running. Try again from /usage when it finishes.");
    ("effect", "self.chat_widget.add_info_message(");
    ("effect", "Box::pin(self.chat_widget.year_recap_action(tui, action, app_server.request_handle())).await;");
  ]);
  ("app/event_dispatch/legacy.rs", "_ => unreachable!(\"synchronous events are handled by dispatch_event\"),", [
  ]);
]

let arm_count = 382

let arm_body variant =
  List.find_map
    (fun (_, pat, ev) ->
      if String.length pat >= String.length variant
         && String.sub pat 0 (String.length variant) = variant
      then Some ev
      else None)
    arm_bodies
