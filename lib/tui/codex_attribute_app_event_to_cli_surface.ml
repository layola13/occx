(* Attribute semantics surface: second embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty).  Upstream codex-rs/tui at 52baeae: the
   next 700 production-semantic attribute occurrences in
   path order after round thirty-nine's first 350
   (app_event.rs HistoryLookupResponse derive .. cli.rs
   no_daemon arg), where production-semantic means a
   non-test file, a non-test-harness head, and not a pure
   test gate (cfg(test) / cfg(all(test, ..)) /
   cfg_attr(test, ..) / path to a test file).  Each entry
   carries source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect; this
   chunk adds the strum / clap / arg / command / inline /
   from heads (strum canonical ids and serialize aliases,
   clap skip/flatten fields, arg long names, inline hints,
   thiserror from-conversion) on top of cfg gating, derive
   trait sets, serde directives, path redirects, default
   variants, error/debug formats, must_use and lint
   allow/expect.  ococ overlap: registry only, no
   replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app_event.rs", 154, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) enum HistoryLookupResponse {");
  ("src/app_event.rs", 173, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ConsolidationScrollbackReflow {");
  ("src/app_event.rs", 183, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum WindowsSandboxEnableMode {");
  ("src/app_event.rs", 184, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "pub(crate) enum WindowsSandboxEnableMode {");
  ("src/app_event.rs", 190, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct ConnectorsSnapshot {");
  ("src/app_event.rs", 191, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "pub(crate) struct ConnectorsSnapshot {");
  ("src/app_event.rs", 196, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum PluginLocation {");
  ("src/app_event.rs", 211, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct PluginRemoteSectionError {");
  ("src/app_event.rs", 220, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum RateLimitSource {");
  ("src/app_event.rs", 229, "derive", "#[derive(Debug)]", "pub(crate) enum RateLimitReadError {");
  ("src/app_event.rs", 247, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum RateLimitRefreshOrigin {");
  ("src/app_event.rs", 266, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum KeymapEditIntent {");
  ("src/app_event.rs", 274, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum KeymapCaptureMode {");
  ("src/app_event.rs", 281, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum TranscriptExportDestination {");
  ("src/app_event.rs", 289, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]", "pub(crate) enum ThreadTitleDestination {");
  ("src/app_event.rs", 298, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum RecapTrigger {");
  ("src/app_event.rs", 304, "derive", "#[derive(Debug)]", "pub(crate) enum SavedSideChatData {");
  ("src/app_event.rs", 313, "derive", "#[derive(Debug)]", "pub(crate) struct AgentsOverviewThreadRefresh {");
  ("src/app_event.rs", 323, "derive", "#[derive(Debug, Default)]", "pub(crate) struct AgentPickerThreadRefresh {");
  ("src/app_event.rs", 331, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct CloudTaskFocus {");
  ("src/app_event.rs", 348, "allow", "#[allow(clippy::large_enum_variant)]", "pub(crate) enum AppEvent {");
  ("src/app_event.rs", 349, "derive", "#[derive(Debug)]", "pub(crate) enum AppEvent {");
  ("src/app_event.rs", 1004, "allow", "#[allow(dead_code)]", "FatalExitRequest(String),");
  ("src/app_event.rs", 1903, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "RefreshWindowsSandbox {");
  ("src/app_event.rs", 1909, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "OpenWindowsSandboxEnablePrompt {");
  ("src/app_event.rs", 1916, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "OpenWindowsSandboxFallbackPrompt {");
  ("src/app_event.rs", 1923, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "BeginWindowsSandboxElevatedSetup {");
  ("src/app_event.rs", 1930, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "BeginWindowsSandboxLegacySetup {");
  ("src/app_event.rs", 1937, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "EnableWindowsSandboxForAgentMode {");
  ("src/app_event.rs", 1945, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "UpdateAskForApprovalPolicy(AskForApproval),");
  ("src/app_event.rs", 2292, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct PermissionProfileSelection {");
  ("src/app_event.rs", 2305, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ExitMode {");
  ("src/app_event.rs", 2319, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum RunningTaskExitAction {");
  ("src/app_event.rs", 2326, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum FeedbackCategory {");
  ("src/app_event.rs", 2335, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct FeedbackShareTarget {");
  ("src/app_event.rs", 2342, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) enum FeedbackDestination {");
  ("src/app_event.rs", 2348, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum FeedbackConsent {");
  ("src/app_event.rs", 2355, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum FeedbackReceipt {");
  ("src/app_event.rs", 2361, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum SideStartMode {");
  ("src/app_event.rs", 2368, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum SideChatRemoval {");
  ("src/app_event.rs", 2375, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct OverviewRemoval {");
  ("src/app_event_sender.rs", 28, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum ViewRouting {");
  ("src/app_event_sender.rs", 37, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct AppEventSender {");
  ("src/app_server_connection.rs", 4, "cfg", "#[cfg(windows)]", "use crate::DEFAULT_IN_PROCESS_CHANNEL_CAPACITY;");
  ("src/app_server_connection.rs", 8, "cfg", "#[cfg(windows)]", "use codex_app_server_client::RemoteAppServerClient;");
  ("src/app_server_connection.rs", 10, "cfg", "#[cfg(windows)]", "use codex_app_server_client::RemoteAppServerConnectArgs;");
  ("src/app_server_connection.rs", 12, "cfg", "#[cfg(windows)]", "use codex_app_server_client::RemoteAppServerEndpoint;");
  ("src/app_server_connection.rs", 14, "cfg", "#[cfg(windows)]", "use codex_utils_absolute_path::AbsolutePathBuf;");
  ("src/app_server_connection.rs", 25, "cfg", "#[cfg(windows)]", "AppServerTarget::LocalDaemon {");
  ("src/app_server_session/account.rs", 14, "derive", "#[derive(Default)]", "pub(crate) struct SessionAccount {");
  ("src/app_server_session/fs/cloud_preview.rs", 17, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) struct ResolvedDocument {");
  ("src/app_server_session/fs/windows_preview.rs", 18, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) enum PreviewError {");
  ("src/app_server_session/fs/windows_preview.rs", 20, "error", "#[error(\"Preview timed out\")]", "Timeout,");
  ("src/app_server_session/fs/windows_preview.rs", 22, "error", "#[error(\"Preview temporarily unavailable\")]", "Temporary,");
  ("src/app_server_session/fs/windows_preview.rs", 24, "error", "#[error(\"File exceeds the 8 MiB preview limit\")]", "TooLarge,");
  ("src/app_server_session/fs/windows_preview.rs", 26, "error", "#[error(\"File is outside the current workspace\")]", "OutsideWorkspace,");
  ("src/app_server_session/fs.rs", 45, "derive", "#[derive(Debug, thiserror::Error, PartialEq, Eq)]", "pub(crate) enum ManualOpen {");
  ("src/app_server_session/fs.rs", 47, "error", "#[error(\"Preview exceeds 8 MiB\")]", "TooLarge,");
  ("src/app_server_session/fs.rs", 49, "error", "#[error(\"Remote file\")]", "Remote,");
  ("src/app_server_session/fs.rs", 53, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) enum PreviewUnavailable {");
  ("src/app_server_session/fs.rs", 55, "error", "#[error(\"Folder previews require a local workspace\")]", "RemoteDirectory,");
  ("src/app_server_session/fs.rs", 57, "error", "#[error(\"Folder changed. Reopen the link.\")]", "TargetChanged,");
  ("src/app_server_session/fs.rs", 59, "error", "#[error(\"Previews busy. Try again.\")]", "Busy,");
  ("src/app_server_session/fs.rs", 61, "error", "#[error(\"Folder exceeds the preview limit\")]", "DirectoryTooLarge,");
  ("src/app_server_session/fs.rs", 63, "error", "#[error(\"Not a UTF-8 text file\")]", "InvalidUtf8,");
  ("src/app_server_session/fs.rs", 65, "error", "#[error(\"Not a text file\")]", "Binary,");
  ("src/app_server_session/fs.rs", 67, "error", "#[error(\"File previews on Windows hosts are unavailable\")]", "Windows,");
  ("src/app_server_session/fs.rs", 94, "derive", "#[derive(serde::Deserialize)]", "struct Workspace {");
  ("src/app_server_session/fs.rs", 98, "derive", "#[derive(serde::Deserialize)]", "struct Response {");
  ("src/app_server_session/fs.rs", 256, "cfg", "#[cfg(windows)]", "if left.infer_path_convention() == Some(PathConvention::Windows) {");
  ("src/app_server_session/fs.rs", 266, "cfg", "#[cfg(windows)]", "pub(crate) mod windows_preview;");
  ("src/app_server_session/fs.rs", 302, "cfg", "#[cfg(unix)]", "options.custom_flags(libc::O_NONBLOCK | libc::O_NOCTTY);");
  ("src/app_server_session/fs.rs", 307, "cfg", "#[cfg(not(windows))]", "if self.can_use_local_desktop() {");
  ("src/app_server_session/history.rs", 41, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) struct IncompleteExport;");
  ("src/app_server_session/history.rs", 42, "error", "#[error(\"some messages may be missing. Try /export again.\")]", "pub(crate) struct IncompleteExport;");
  ("src/app_server_session/history.rs", 45, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum HistoryHydrationScope<'a> {");
  ("src/app_server_session/history.rs", 215, "derive", "#[derive(Clone, derive_more::Debug, Default)]", "pub(crate) struct ThreadHistoryPagination {");
  ("src/app_server_session/history.rs", 216, "debug", "#[debug(\"ThreadHistoryPagination(..)\")]", "pub(crate) struct ThreadHistoryPagination {");
  ("src/app_server_session/history.rs", 250, "derive", "#[derive(Default)]", "pub(crate) struct CloudSteerReceipts {");
  ("src/app_server_session/models.rs", 27, "derive", "#[derive(Default)]", "pub(super) struct StartupModels {");
  ("src/app_server_session/models.rs", 34, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum ModelQuery<'a> {");
  ("src/app_server_session/network_policy.rs", 23, "derive", "#[derive(Clone)]", "pub(crate) struct NetworkPolicy {");
  ("src/app_server_session/side_chat_history.rs", 85, "derive", "#[derive(Debug)]", "pub(crate) struct SideChat {");
  ("src/app_server_session/startup_launch.rs", 13, "derive", "#[derive(Clone, Default)]", "pub(crate) struct StartupLaunchChoices {");
  ("src/app_server_session/startup_launch.rs", 35, "derive", "#[derive(Clone)]", "pub(crate) struct ProviderModelFallback {");
  ("src/app_server_session/startup_launch.rs", 47, "derive", "#[derive(Clone, Default)]", "pub(super) enum StartupSandbox {");
  ("src/app_server_session/startup_launch.rs", 49, "default", "#[default]", "Server,");
  ("src/app_server_session/startup_launch.rs", 56, "derive", "#[derive(Clone, Default)]", "pub(crate) enum StartupApprovalPolicy {");
  ("src/app_server_session/startup_launch.rs", 58, "default", "#[default]", "ResolvedConfig,");
  ("src/app_server_session/startup_launch.rs", 66, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) enum StartupApprovalsReviewer {");
  ("src/app_server_session/startup_launch.rs", 68, "default", "#[default]", "Config,");
  ("src/app_server_session/statusline.rs", 16, "derive", "#[derive(serde::Deserialize)]", "struct PolicyConfig {");
  ("src/app_server_session/user_message_submission.rs", 54, "derive", "#[derive(Debug)]", "pub(crate) enum UserMessageSubmissionFailure {");
  ("src/app_server_session/user_message_submission.rs", 86, "derive", "#[derive(Clone)]", "pub(crate) struct CloudModelSelection {");
  ("src/app_server_session/user_message_submission.rs", 92, "derive", "#[derive(Clone, Default)]", "pub(crate) struct CloudTurnSettings {");
  ("src/app_server_session/user_message_submission.rs", 109, "derive", "#[derive(Clone, Default)]", "pub(crate) struct PendingCloudTurnSettings(Arc<Mutex<HashMap<ThreadId, CloudTurnSettings>>>);");
  ("src/app_server_session/user_message_submission.rs", 387, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum ActiveTurnSteerRace {");
  ("src/app_server_session.rs", 220, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ForkGoalContinuation {");
  ("src/app_server_session.rs", 226, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) enum ForkPermissionMode {");
  ("src/app_server_session.rs", 239, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum ForkPresentation {");
  ("src/app_server_session.rs", 247, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum SideChatStorage {");
  ("src/app_server_session.rs", 270, "derive", "#[derive(Clone, Copy, Debug, PartialEq)]", "enum ForkConfigSource<'a> {");
  ("src/app_server_session.rs", 277, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ThreadHistorySupport {");
  ("src/app_server_session.rs", 400, "derive", "#[derive(Clone)]", "pub(crate) struct AppServerBootstrap {");
  ("src/app_server_session.rs", 422, "derive", "#[derive(Debug)]", "pub(crate) struct AttachmentMetadata {");
  ("src/app_server_session.rs", 437, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum ResumeClaim {");
  ("src/app_server_session.rs", 439, "default", "#[default]", "Unclaimed,");
  ("src/app_server_session.rs", 448, "derive", "#[derive(Debug, Default)]", "pub(crate) struct ResumeLocks<T = ResumeClaim> {");
  ("src/app_server_session.rs", 580, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ThreadParamsMode {");
  ("src/app_server_session.rs", 589, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ThreadSettingsOwner {");
  ("src/app_server_session.rs", 598, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum ResumeModelSettings {");
  ("src/app_server_session.rs", 634, "derive", "#[derive(Debug)]", "pub(crate) struct SidebarFork {");
  ("src/app_server_session.rs", 643, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct AppServerStartedThread {");
  ("src/app_server_session.rs", 698, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum TurnPermissionsOverride {");
  ("src/app_server_session.rs", 708, "derive", "#[derive(Debug, thiserror::Error)]", "\"the selected permission profile cannot be safely represented by the legacy app-server sandbox policy; select a named or legacy-compatible p");
  ("src/app_server_session.rs", 709, "error", "#[error( \"the selected permission profile cannot be safely represented by the legacy app-server sandbox policy; select a named or legacy-compatible permission profile\" )]", "pub(crate) struct UnsupportedLegacyPermissionProfile;");
  ("src/app_server_session.rs", 1713, "expect", "#[expect( clippy::too_many_arguments, reason = \"fork position and named permissions are independent\" )]", "pub(crate) async fn fork_thread_at(");
  ("src/app_server_session.rs", 1897, "expect", "#[expect( clippy::too_many_arguments, reason = \"keep local preferences separate while the legacy Config parameter is still required\" )]", "async fn fork_thread_at_with_presentation(");
  ("src/app_server_session.rs", 2575, "allow", "#[allow(clippy::too_many_arguments)]", "async fn turn_start(");
  ("src/app_server_session.rs", 3966, "expect", "#[expect( clippy::too_many_arguments, reason = \"session mapping keeps explicit fields\" )]", "async fn thread_session_state_from_thread_response(");
  ("src/approval_events.rs", 22, "derive", "#[derive(Debug, Clone, Serialize, Deserialize)]", "pub(crate) struct ExecApprovalRequestEvent {");
  ("src/approval_events.rs", 24, "serde", "#[serde(default)]", "pub(crate) kind: CommandExecutionApprovalKind,");
  ("src/approval_events.rs", 27, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) approval_id: Option<String>,");
  ("src/approval_events.rs", 29, "serde", "#[serde(default)]", "pub(crate) turn_id: String,");
  ("src/approval_events.rs", 31, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) environment_id: Option<String>,");
  ("src/approval_events.rs", 36, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) proposed_execpolicy_amendment: Option<ExecPolicyAmendment>,");
  ("src/approval_events.rs", 38, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) proposed_network_policy_amendments: Option<Vec<NetworkPolicyAmendment>>,");
  ("src/approval_events.rs", 40, "serde", "#[serde(default)]", "pub(crate) available_decisions: Option<Vec<CommandExecutionApprovalDecision>>,");
  ("src/approval_events.rs", 42, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) network_approval_context: Option<NetworkApprovalContext>,");
  ("src/approval_events.rs", 44, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) additional_permissions: Option<AdditionalPermissionProfile>,");
  ("src/approval_events.rs", 113, "derive", "#[derive(Debug, Clone, Serialize, Deserialize)]", "pub(crate) struct ApplyPatchApprovalRequestEvent {");
  ("src/approval_events.rs", 116, "serde", "#[serde(default)]", "pub(crate) turn_id: String,");
  ("src/approval_events.rs", 119, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) reason: Option<String>,");
  ("src/approval_events.rs", 121, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) grant_root: Option<PathBuf>,");
  ("src/assistant_directives.rs", 15, "derive", "#[derive(Debug, Eq, PartialEq)]", "pub(crate) struct AssistantDirective<'source> {");
  ("src/assistant_directives.rs", 24, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "pub(crate) enum QuoteEscaping {");
  ("src/async_question_reply.rs", 11, "derive", "#[derive(Clone, Debug, Deserialize, PartialEq, Eq)]", "pub(crate) struct AsyncQuestionReply {");
  ("src/async_question_reply.rs", 12, "serde", "#[serde(rename_all = \"camelCase\")]", "pub(crate) struct AsyncQuestionReply {");
  ("src/async_question_reply.rs", 64, "derive", "#[derive(Deserialize)]", "enum Replies {");
  ("src/async_question_reply.rs", 65, "serde", "#[serde(untagged)]", "enum Replies {");
  ("src/auto_review_denials.rs", 9, "derive", "#[derive(Debug, Default)]", "pub(crate) struct RecentAutoReviewDenials {");
  ("src/backend_banners.rs", 18, "derive", "#[derive(Clone, Debug, Deserialize, PartialEq, Eq)]", "pub(crate) struct BackendBanner {");
  ("src/backend_banners.rs", 27, "serde", "#[serde(default)]", "pub(crate) fallback_model_slugs: Vec<String>,");
  ("src/backend_banners.rs", 29, "serde", "#[serde(default)]", "pub(crate) presentation: BannerPresentation,");
  ("src/backend_banners.rs", 32, "serde", "#[serde(skip)]", "pub(crate) account_id: String,");
  ("src/backend_banners.rs", 34, "serde", "#[serde(skip)]", "pub(crate) plan_type: Option<PlanType>,");
  ("src/backend_banners.rs", 38, "derive", "#[derive(Clone, Debug, Default, Deserialize, PartialEq, Eq)]", "pub(crate) enum BannerPresentation {");
  ("src/backend_banners.rs", 39, "serde", "#[serde(rename_all = \"snake_case\")]", "pub(crate) enum BannerPresentation {");
  ("src/backend_banners.rs", 41, "default", "#[default]", "Inline,");
  ("src/backend_banners.rs", 46, "derive", "#[derive(Clone, Debug, Deserialize, PartialEq, Eq)]", "pub(crate) struct BackendBannerCta {");
  ("src/backend_id.rs", 13, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, Ord, PartialEq, PartialOrd)]", "pub(crate) struct BackendId(uuid::Uuid);");
  ("src/backend_id.rs", 29, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "pub(crate) struct ThreadKey {");
  ("src/backend_id.rs", 38, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct ThreadViewId {");
  ("src/bottom_pane/actionable_banner.rs", 31, "derive", "#[derive(Default)]", "pub(crate) struct ActionableBanner {");
  ("src/bottom_pane/actionable_banner.rs", 43, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(crate) enum BannerDismissal {");
  ("src/bottom_pane/actionable_banner.rs", 45, "default", "#[default]", "Dismissible,");
  ("src/bottom_pane/app_link_view.rs", 46, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum AppLinkScreen {");
  ("src/bottom_pane/app_link_view.rs", 52, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum AppLinkSuggestionType {");
  ("src/bottom_pane/app_link_view.rs", 60, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct AppLinkElicitationTarget {");
  ("src/bottom_pane/app_link_view.rs", 67, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct AppLinkViewParams {");
  ("src/bottom_pane/approval_overlay.rs", 70, "derive", "#[derive(Clone, Debug)]", "pub(crate) enum ApprovalRequest {");
  ("src/bottom_pane/approval_overlay.rs", 78, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ExecApprovalRequest {");
  ("src/bottom_pane/approval_overlay.rs", 92, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct PermissionsApprovalRequest {");
  ("src/bottom_pane/approval_overlay.rs", 120, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ApplyPatchApprovalRequest {");
  ("src/bottom_pane/approval_overlay.rs", 130, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct McpElicitationApprovalRequest {");
  ("src/bottom_pane/approval_overlay.rs", 835, "derive", "#[derive(Clone)]", "enum ApprovalDecision {");
  ("src/bottom_pane/approval_overlay.rs", 843, "derive", "#[derive(Clone, Copy)]", "enum PermissionsDecision {");
  ("src/bottom_pane/approval_overlay.rs", 851, "derive", "#[derive(Clone)]", "struct ApprovalOption {");
  ("src/bottom_pane/approval_overlay.rs", 2274, "cfg", "#[cfg(windows)]", "let (foreign_path, foreign_move_path) = (\"/remote/old.txt\", \"/remote/new.txt\");");
  ("src/bottom_pane/approval_overlay.rs", 2276, "cfg", "#[cfg(not(windows))]", "let (foreign_path, foreign_move_path) = (r\"C:\\workspace\\old.txt\", r\"C:\\workspace\\new.txt\");");
  ("src/bottom_pane/async_questions/mod.rs", 43, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "enum DraftAnswer {");
  ("src/bottom_pane/async_questions/mod.rs", 51, "derive", "#[derive(Debug, Clone, PartialEq)]", "struct PendingQuestion {");
  ("src/bottom_pane/async_questions/mod.rs", 63, "derive", "#[derive(Debug, Clone, Default, PartialEq)]", "pub(crate) struct QuestionState {");
  ("src/bottom_pane/async_questions/options.rs", 10, "derive", "#[derive(Default)]", "pub(super) struct OptionViewport {");
  ("src/bottom_pane/async_questions/state.rs", 6, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum PageAction {");
  ("src/bottom_pane/bottom_pane_view.rs", 15, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ViewCompletion {");
  ("src/bottom_pane/bottom_pane_view.rs", 22, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(crate) enum ViewPresentation {");
  ("src/bottom_pane/bottom_pane_view.rs", 24, "default", "#[default]", "Inline,");
  ("src/bottom_pane/bottom_pane_view.rs", 137, "allow", "#[allow(dead_code)]", "fn active_tab_id(&self) -> Option<&str> {");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 22, "derive", "#[derive(Debug, Default)]", "pub(super) struct AttachmentState {");
  ("src/bottom_pane/chat_composer/completion_target.rs", 311, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum DollarQueryKind {");
  ("src/bottom_pane/chat_composer/draft_state.rs", 20, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) struct CommandPrefixHandling {");
  ("src/bottom_pane/chat_composer/draft_state.rs", 234, "derive", "#[derive(Clone, Debug)]", "pub(super) struct ComposerMentionBinding {");
  ("src/bottom_pane/chat_composer/edit_history.rs", 27, "derive", "#[derive(Debug)]", "enum TypingEdit {");
  ("src/bottom_pane/chat_composer/edit_history.rs", 36, "derive", "#[derive(Debug, Default)]", "pub(super) struct EditHistory {");
  ("src/bottom_pane/chat_composer/footer_state.rs", 64, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum TranscriptFocus {");
  ("src/bottom_pane/chat_composer/footer_state.rs", 82, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(crate) enum CommandPopupPlacement {");
  ("src/bottom_pane/chat_composer/footer_state.rs", 84, "default", "#[default]", "AboveComposer,");
  ("src/bottom_pane/chat_composer/footer_state.rs", 92, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) struct ComposerRenderOptions<'a> {");
  ("src/bottom_pane/chat_composer/footer_state.rs", 500, "derive", "#[derive(Clone, Debug)]", "pub(super) struct FooterFlash {");
  ("src/bottom_pane/chat_composer/history_search.rs", 25, "path", "#[path = \"history_search_draft.rs\"]", "mod draft;");
  ("src/bottom_pane/chat_composer/history_search.rs", 61, "derive", "#[derive(Debug)]", "pub(super) struct HistorySearchSession {");
  ("src/bottom_pane/chat_composer/history_search.rs", 94, "derive", "#[derive(Clone, Debug)]", "enum HistorySearchStatus {");
  ("src/bottom_pane/chat_composer/mouse.rs", 18, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) enum ClipboardPasteTarget {");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 17, "derive", "#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]", "enum Kind {");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 74, "derive", "#[derive(Default)]", "pub(super) struct Hints {");
  ("src/bottom_pane/chat_composer/passive_hints.rs", 80, "derive", "#[derive(Default, Clone, Copy)]", "struct Row {");
  ("src/bottom_pane/chat_composer/paste_input.rs", 20, "cfg", "#[cfg(unix)]", "use std::os::unix::fs::OpenOptionsExt;");
  ("src/bottom_pane/chat_composer/paste_input.rs", 32, "cfg", "#[cfg(unix)]", "options.custom_flags(libc::O_NONBLOCK);");
  ("src/bottom_pane/chat_composer/popup_state.rs", 90, "derive", "#[derive(Default)]", "pub(super) struct PopupState {");
  ("src/bottom_pane/chat_composer/popup_state.rs", 112, "derive", "#[derive(Default)]", "pub(super) enum ActivePopup {");
  ("src/bottom_pane/chat_composer/popup_state.rs", 114, "default", "#[default]", "None,");
  ("src/bottom_pane/chat_composer/reconnect.rs", 14, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct DisconnectedCommandState {");
  ("src/bottom_pane/chat_composer/reconnect.rs", 51, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum RestrictedInputMode {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 55, "derive", "#[derive(PartialEq)]", "enum Source {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 68, "derive", "#[derive(PartialEq)]", "struct Target {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 37, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum SlashValidation {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 43, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum SlashPopupInputMode {");
  ("src/bottom_pane/chat_composer/sparkle.rs", 34, "path", "#[path = \"sparkle_field.rs\"]", "mod field;");
  ("src/bottom_pane/chat_composer/sparkle.rs", 41, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum SparkleDraft {");
  ("src/bottom_pane/chat_composer/sparkle.rs", 43, "default", "#[default]", "Untouched,");
  ("src/bottom_pane/chat_composer/sparkle.rs", 49, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "enum Phase {");
  ("src/bottom_pane/chat_composer/sparkle.rs", 51, "default", "#[default]", "Unarmed,");
  ("src/bottom_pane/chat_composer/vim_register.rs", 19, "derive", "#[derive(Clone)]", "enum RegisterPayload {");
  ("src/bottom_pane/chat_composer/vim_register.rs", 31, "derive", "#[derive(Default)]", "pub(super) struct VimRegister {");
  ("src/bottom_pane/chat_composer.rs", 532, "derive", "#[derive(Debug, PartialEq)]", "pub enum InputResult {");
  ("src/bottom_pane/chat_composer.rs", 617, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum QueuedInputAction {");
  ("src/bottom_pane/chat_composer.rs", 627, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum PendingPasteHandling {");
  ("src/bottom_pane/chat_composer.rs", 634, "derive", "#[derive(Clone, Copy, Debug)]", "pub(crate) struct ChatComposerConfig {");
  ("src/bottom_pane/chat_composer.rs", 751, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum ShellPrefixHandling {");
  ("src/bottom_pane/chat_composer.rs", 757, "derive", "#[derive(Clone, Debug, Default, PartialEq)]", "pub(crate) struct ComposerDraft {");
  ("src/bottom_pane/chat_composer.rs", 770, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct ComposerDraftSnapshot {");
  ("src/bottom_pane/chat_composer.rs", 1126, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "pub(crate) fn set_app_event_sender(&mut self, app_event_tx: AppEventSender) {");
  ("src/bottom_pane/chat_composer.rs", 1247, "cfg", "#[cfg(target_os = \"windows\")]", "pub fn set_windows_degraded_sandbox_active(&mut self, enabled: bool) {");
  ("src/bottom_pane/chat_composer.rs", 2169, "inline", "#[inline]", "fn clamp_to_char_boundary(text: &str, pos: usize) -> usize {");
  ("src/bottom_pane/chat_composer.rs", 2197, "inline", "#[inline]", "fn handle_non_ascii_char(&mut self, input: KeyEvent, now: Instant) -> (InputResult, bool) {");
  ("src/bottom_pane/chat_composer.rs", 4559, "allow", "#[allow(dead_code)]", "pub(crate) fn set_input_enabled(&mut self, enabled: bool, placeholder: Option<String>) {");
  ("src/bottom_pane/chat_composer.rs", 7215, "cfg", "#[cfg(unix)]", "{");
  ("src/bottom_pane/chat_composer.rs", 7222, "cfg", "#[cfg(not(unix))]", "std::fs::create_dir_all(&cache).unwrap();");
  ("src/bottom_pane/chat_composer_history.rs", 32, "path", "#[path = \"chat_composer_history/search_batch.rs\"]", "mod search_batch;");
  ("src/bottom_pane/chat_composer_history.rs", 41, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct HistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 149, "derive", "#[derive(Clone)]", "pub(crate) struct ChatComposerHistory {");
  ("src/bottom_pane/chat_composer_history.rs", 185, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum HistorySearchDirection {");
  ("src/bottom_pane/chat_composer_history.rs", 200, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) enum HistorySearchResult {");
  ("src/bottom_pane/chat_composer_history.rs", 213, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) enum HistoryEntryResponse {");
  ("src/bottom_pane/chat_composer_history.rs", 228, "derive", "#[derive(Clone, Debug)]", "struct HistorySearchState {");
  ("src/bottom_pane/chat_composer_history.rs", 247, "derive", "#[derive(Clone, Debug)]", "struct UniqueHistoryMatch {");
  ("src/bottom_pane/chat_composer_history.rs", 259, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum PendingHistorySearch {");
  ("src/bottom_pane/command_popup.rs", 37, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum CommandItem {");
  ("src/bottom_pane/command_popup.rs", 54, "derive", "#[derive(Clone, Copy, Debug, Default)]", "pub(crate) struct CommandPopupFlags {");
  ("src/bottom_pane/command_popup.rs", 596, "cfg", "#[cfg(any(target_os = \"macos\", target_os = \"windows\"))]", "fn app_command_popup_snapshot() {");
  ("src/bottom_pane/command_popup.rs", 615, "cfg", "#[cfg(any(target_os = \"macos\", target_os = \"windows\"))]", "fn voice_command_popup_snapshot() {");
  ("src/bottom_pane/composer_gap.rs", 11, "derive", "#[derive(Default)]", "pub(crate) struct ComposerGap {");
  ("src/bottom_pane/effort_ignition.rs", 35, "path", "#[path = \"effort_ignition_styles.rs\"]", "mod styles;");
  ("src/bottom_pane/effort_ignition.rs", 57, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum EffortTier {");
  ("src/bottom_pane/effort_ignition.rs", 63, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum IgnitionStyle {");
  ("src/bottom_pane/effort_status_line.rs", 69, "derive", "#[derive(Clone, Copy)]", "enum TransitionPhase {");
  ("src/bottom_pane/feedback_view.rs", 30, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum FeedbackAudience {");
  ("src/bottom_pane/footer.rs", 53, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct FooterProps {");
  ("src/bottom_pane/footer.rs", 76, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum CollaborationModeIndicator {");
  ("src/bottom_pane/footer.rs", 81, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) enum GoalStatusIndicator {");
  ("src/bottom_pane/footer.rs", 95, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) struct FooterKeyHints {");
  ("src/bottom_pane/footer.rs", 168, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum FooterMode {");
  ("src/bottom_pane/footer.rs", 291, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum SummaryHintKind {");
  ("src/bottom_pane/footer.rs", 300, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "struct LeftSideState {");
  ("src/bottom_pane/hooks_browser_render.rs", 14, "allow", "#[allow(clippy::disallowed_methods)]", "fn event_parts(&self, width: u16) -> (Vec<Line<'static>>, Vec<Line<'static>>) {");
  ("src/bottom_pane/hooks_browser_view.rs", 46, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "enum HooksBrowserPage {");
  ("src/bottom_pane/hooks_browser_view.rs", 279, "allow", "#[allow(clippy::disallowed_methods)]", "fn handler_header_lines(");
  ("src/bottom_pane/hooks_browser_view.rs", 302, "allow", "#[allow(clippy::disallowed_methods)]", "fn event_table_lines(&self) -> Vec<Line<'static>> {");
  ("src/bottom_pane/hooks_browser_view.rs", 382, "allow", "#[allow(clippy::disallowed_methods)]", "fn event_page_lines(&self) -> Vec<Line<'static>> {");
  ("src/bottom_pane/hooks_browser_view.rs", 402, "allow", "#[allow(clippy::disallowed_methods)]", "fn handler_row_lines(&self, event_name: HookEventName, width: usize) -> Vec<Line<'static>> {");
  ("src/bottom_pane/hooks_browser_view.rs", 637, "path", "#[path = \"hooks_browser_render.rs\"]", "mod render;");
  ("src/bottom_pane/hooks_browser_view.rs", 821, "allow", "#[allow(clippy::too_many_arguments)]", "pub(super) fn hook(");
  ("src/bottom_pane/list_selection_view.rs", 80, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum SideContentWidth {");
  ("src/bottom_pane/list_selection_view.rs", 120, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum SelectionRowDisplay {");
  ("src/bottom_pane/list_selection_view.rs", 122, "default", "#[default]", "Wrapped,");
  ("src/bottom_pane/list_selection_view.rs", 150, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct SelectionToggleState {");
  ("src/bottom_pane/list_selection_view.rs", 172, "derive", "#[derive(Default)]", "pub(crate) struct SelectionItem {");
  ("src/bottom_pane/list_selection_view.rs", 342, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) enum SearchMode {");
  ("src/bottom_pane/list_selection_view.rs", 344, "default", "#[default]", "Immediate,");
  ("src/bottom_pane/mcp_server_elicitation.rs", 90, "derive", "#[derive(Clone, PartialEq, Default)]", "struct ComposerDraft {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 116, "derive", "#[derive(Clone, Debug, PartialEq)]", "struct McpServerElicitationOption {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 123, "derive", "#[derive(Clone, Debug, PartialEq)]", "enum McpServerElicitationFieldInput {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 135, "derive", "#[derive(Clone, Debug, PartialEq)]", "struct McpServerElicitationField {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 144, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "enum McpServerElicitationResponseMode {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 150, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ToolSuggestionToolType {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 156, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ToolSuggestionType {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 162, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct ToolSuggestionRequest {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 172, "derive", "#[derive(Clone, Debug, PartialEq)]", "struct McpToolApprovalDisplayParam {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 179, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct McpServerElicitationFormRequest {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 193, "derive", "#[derive(Default)]", "struct McpServerElicitationAnswerState {");
  ("src/bottom_pane/memories_settings_view.rs", 38, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum MemoriesSetting {");
  ("src/bottom_pane/memories_settings_view.rs", 44, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum MemoriesAction {");
  ("src/bottom_pane/mentions_v2/candidate.rs", 11, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum Selection {");
  ("src/bottom_pane/mentions_v2/candidate.rs", 23, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]", "pub(super) enum MentionType {");
  ("src/bottom_pane/mentions_v2/candidate.rs", 59, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct Candidate {");
  ("src/bottom_pane/mentions_v2/candidate.rs", 69, "derive", "#[derive(Clone, Debug)]", "pub(super) struct SearchResult {");
  ("src/bottom_pane/mentions_v2/popup.rs", 130, "derive", "#[derive(Default)]", "struct FileSearch {");
  ("src/bottom_pane/mentions_v2/search_mode.rs", 3, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum SearchMode {");
  ("src/bottom_pane/mod.rs", 144, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct LocalImageAttachment {");
  ("src/bottom_pane/mod.rs", 150, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct MentionBinding {");
  ("src/bottom_pane/mod.rs", 281, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum CancellationEvent {");
  ("src/bottom_pane/mod.rs", 690, "cfg", "#[cfg(target_os = \"windows\")]", "pub fn set_windows_degraded_sandbox_active(&mut self, enabled: bool) {");
  ("src/bottom_pane/mod.rs", 1371, "allow", "#[allow(dead_code)]", "pub(crate) fn set_composer_input_enabled(");
  ("src/bottom_pane/mod.rs", 3310, "derive", "#[derive(Default)]", "struct DismissibleView {");
  ("src/bottom_pane/mod.rs", 3377, "derive", "#[derive(Default)]", "struct CoveredEvents {");
  ("src/bottom_pane/mod.rs", 3431, "derive", "#[derive(Default)]", "struct CompletingView {");
  ("src/bottom_pane/mod.rs", 4683, "derive", "#[derive(Default)]", "struct EscRoutingView {");
  ("src/bottom_pane/mod.rs", 4743, "derive", "#[derive(Default)]", "struct CountingView {");
  ("src/bottom_pane/mod.rs", 4798, "derive", "#[derive(Default)]", "struct BlockingView {");
  ("src/bottom_pane/mod.rs", 4818, "derive", "#[derive(Default)]", "struct PasteCompletesView {");
  ("src/bottom_pane/multi_select_picker.rs", 786, "allow", "#[allow(dead_code)]", "pub fn on_change<F>(mut self, callback: F) -> Self");
  ("src/bottom_pane/paste_burst.rs", 168, "cfg", "#[cfg(not(windows))]", "const PASTE_BURST_ACTIVE_IDLE_TIMEOUT: Duration = Duration::from_millis(8);");
  ("src/bottom_pane/paste_burst.rs", 170, "cfg", "#[cfg(windows)]", "const PASTE_BURST_ACTIVE_IDLE_TIMEOUT: Duration = Duration::from_millis(60);");
  ("src/bottom_pane/paste_burst.rs", 173, "derive", "#[derive(Clone, Default)]", "pub(crate) struct PasteBurst {");
  ("src/bottom_pane/picker_style.rs", 20, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum PickerSurface {");
  ("src/bottom_pane/picker_style.rs", 22, "default", "#[default]", "Terminal,");
  ("src/bottom_pane/picker_usage.rs", 30, "derive", "#[derive(PartialEq)]", "struct Storage {");
  ("src/bottom_pane/picker_usage.rs", 36, "derive", "#[derive(Default)]", "pub(crate) struct PickerUsage {");
  ("src/bottom_pane/picker_usage.rs", 67, "derive", "#[derive(Default)]", "pub(super) struct SelectionHistory {");
  ("src/bottom_pane/request_user_input/layout.rs", 260, "derive", "#[derive(Clone, Copy, Debug)]", "struct LayoutPlan {");
  ("src/bottom_pane/request_user_input/layout.rs", 271, "derive", "#[derive(Clone, Copy, Debug)]", "struct OptionsLayoutArgs {");
  ("src/bottom_pane/request_user_input/mod.rs", 75, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum Focus {");
  ("src/bottom_pane/request_user_input/mod.rs", 81, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum AutoResolutionTiming {");
  ("src/bottom_pane/request_user_input/mod.rs", 102, "derive", "#[derive(Default, Clone, PartialEq)]", "struct ComposerDraft {");
  ("src/bottom_pane/request_user_input/mod.rs", 140, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct UserInputRequest {");
  ("src/bottom_pane/request_user_input/paging.rs", 16, "derive", "#[derive(Default)]", "struct Viewport {");
  ("src/bottom_pane/request_user_input/render.rs", 508, "derive", "#[derive(Clone, Copy)]", "struct BreakPoint {");
  ("src/bottom_pane/scroll_state.rs", 48, "derive", "#[derive(Debug, Default, Clone, Copy, PartialEq)]", "pub(crate) struct ScrollState {");
  ("src/bottom_pane/selection_popup_common.rs", 24, "path", "#[path = \"selection_row_links.rs\"]", "mod hyperlinks;");
  ("src/bottom_pane/selection_popup_common.rs", 36, "derive", "#[derive(Default)]", "pub(crate) struct GenericDisplayRow {");
  ("src/bottom_pane/selection_popup_common.rs", 58, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum ColumnWidthMode {");
  ("src/bottom_pane/selection_popup_common.rs", 61, "default", "#[default]", "AutoVisible,");
  ("src/bottom_pane/selection_popup_common.rs", 68, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) struct ColumnWidthConfig {");
  ("src/bottom_pane/selection_popup_common.rs", 299, "derive", "#[derive(Clone, Copy)]", "struct WrappedViewport {");
  ("src/bottom_pane/selection_popup_common.rs", 383, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) struct RenderedRows {");
  ("src/bottom_pane/selection_row_layout.rs", 11, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum SelectionDescriptionLayout {");
  ("src/bottom_pane/selection_row_layout.rs", 13, "default", "#[default]", "Columns,");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 32, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Geometry {");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 70, "derive", "#[derive(Clone, Copy)]", "struct Cap<'a>(KeyCode, &'a str, usize);");
  ("src/bottom_pane/shortcut_overlay/keyboard.rs", 141, "derive", "#[derive(Default)]", "struct Row {");
  ("src/bottom_pane/shortcut_overlay.rs", 39, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) struct ShortcutGuideKeys {");
  ("src/bottom_pane/shortcut_overlay.rs", 79, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum ShortcutView {");
  ("src/bottom_pane/shortcut_overlay.rs", 81, "default", "#[default]", "List,");
  ("src/bottom_pane/shortcut_overlay.rs", 109, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) struct ModifierLayers {");
  ("src/bottom_pane/skill_popup.rs", 29, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct MentionItem {");
  ("src/bottom_pane/skill_popup.rs", 41, "derive", "#[derive(Clone, Default, PartialEq, Eq)]", "pub(crate) struct CloudSkillList {");
  ("src/bottom_pane/skill_popup.rs", 121, "derive", "#[derive(Clone, Copy, Eq, Ord, PartialEq, PartialOrd)]", "enum MatchTier {");
  ("src/bottom_pane/slash_commands.rs", 13, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct ServiceTierCommand {");
  ("src/bottom_pane/slash_commands.rs", 20, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum SlashCommandItem {");
  ("src/bottom_pane/slash_commands.rs", 63, "derive", "#[derive(Clone, Copy, Debug, Default)]", "pub(crate) struct BuiltinCommandFlags {");
  ("src/bottom_pane/status_line.rs", 23, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum StatusLineFocus {");
  ("src/bottom_pane/status_line.rs", 30, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct StatusLine(StatusContent);");
  ("src/bottom_pane/status_line.rs", 33, "derive", "#[derive(Clone, Debug, PartialEq)]", "enum StatusContent {");
  ("src/bottom_pane/status_line.rs", 39, "derive", "#[derive(Debug)]", "struct CachedLayout<C, L> {");
  ("src/bottom_pane/status_line_setup.rs", 55, "derive", "#[derive(EnumIter, EnumString, Display, Debug, Clone, Copy, Eq, PartialEq, Ord, PartialOrd)]", "pub(crate) enum StatusLineItem {");
  ("src/bottom_pane/status_line_setup.rs", 56, "strum", "#[strum(serialize_all = \"kebab_case\")]", "pub(crate) enum StatusLineItem {");
  ("src/bottom_pane/status_line_setup.rs", 59, "strum", "#[strum(to_string = \"model\", serialize = \"model-name\")]", "ModelName,");
  ("src/bottom_pane/status_line_setup.rs", 72, "strum", "#[strum( to_string = \"project-name\", serialize = \"project\", serialize = \"project-root\" )]", "ProjectRoot,");
  ("src/bottom_pane/status_line_setup.rs", 92, "strum", "#[strum(to_string = \"run-state\", serialize = \"status\")]", "Status,");
  ("src/bottom_pane/status_line_setup.rs", 99, "strum", "#[strum(to_string = \"approval-mode\", serialize = \"approval\")]", "ApprovalMode,");
  ("src/bottom_pane/status_line_setup.rs", 108, "strum", "#[strum(to_string = \"context-used\", serialize = \"context-usage\")]", "ContextUsed,");
  ("src/bottom_pane/status_line_setup.rs", 139, "strum", "#[strum(to_string = \"thread-id\", serialize = \"session-id\")]", "SessionId,");
  ("src/bottom_pane/status_line_setup.rs", 167, "strum", "#[strum(to_string = \"provider\", serialize = \"model-provider\")]", "Provider,");
  ("src/bottom_pane/status_line_style.rs", 22, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq, serde::Deserialize, serde::Serialize)]", "test,");
  ("src/bottom_pane/status_line_style.rs", 29, "serde", "#[serde(rename = \"status-model\")]", "Model,");
  ("src/bottom_pane/status_line_style.rs", 31, "serde", "#[serde(rename = \"status-path\")]", "Path,");
  ("src/bottom_pane/status_line_style.rs", 33, "serde", "#[serde(rename = \"status-branch\")]", "Branch,");
  ("src/bottom_pane/status_line_style.rs", 35, "serde", "#[serde(rename = \"status-state\")]", "State,");
  ("src/bottom_pane/status_line_style.rs", 37, "serde", "#[serde(rename = \"status-usage\")]", "Usage,");
  ("src/bottom_pane/status_line_style.rs", 39, "serde", "#[serde(rename = \"status-limit\")]", "Limit,");
  ("src/bottom_pane/status_line_style.rs", 41, "serde", "#[serde(rename = \"status-metadata\")]", "Metadata,");
  ("src/bottom_pane/status_line_style.rs", 43, "serde", "#[serde(rename = \"status-mode\")]", "Mode,");
  ("src/bottom_pane/status_line_style.rs", 45, "serde", "#[serde(rename = \"status-thread\")]", "Thread,");
  ("src/bottom_pane/status_line_style.rs", 47, "serde", "#[serde(rename = \"status-progress\")]", "Progress,");
  ("src/bottom_pane/status_line_style.rs", 195, "allow", "#[allow(clippy::disallowed_methods)]", "fn soften_status_line_color(color: Color) -> Color {");
  ("src/bottom_pane/status_line_style.rs", 326, "allow", "#[allow(clippy::disallowed_methods)]", "fn status_line_segments_soften_rgb_theme_styles_without_dimming_text() {");
  ("src/bottom_pane/status_surface_preview.rs", 14, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq, Ord, PartialOrd)]", "pub(crate) enum StatusSurfacePreviewItem {");
  ("src/bottom_pane/status_surface_preview.rs", 136, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "struct PreviewValue {");
  ("src/bottom_pane/status_surface_preview.rs", 142, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct StatusSurfacePreviewData {");
  ("src/bottom_pane/textarea/editing.rs", 10, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) struct EditTarget {");
  ("src/bottom_pane/textarea/hyperlinks.rs", 16, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct HyperlinkCache {");
  ("src/bottom_pane/textarea/mouse.rs", 11, "derive", "#[derive(Debug)]", "pub(super) struct MouseSelection {");
  ("src/bottom_pane/textarea/paste_anchor.rs", 7, "derive", "#[derive(Debug)]", "pub(super) struct PasteAnchor {");
  ("src/bottom_pane/textarea/register.rs", 9, "derive", "#[derive(Default)]", "pub(super) struct RegisterElements {");
  ("src/bottom_pane/textarea/vim.rs", 7, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimMode {");
  ("src/bottom_pane/textarea/vim.rs", 17, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimOperator {");
  ("src/bottom_pane/textarea/vim.rs", 24, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimPending {");
  ("src/bottom_pane/textarea/vim.rs", 40, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimFindMotion {");
  ("src/bottom_pane/textarea/vim.rs", 48, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimMotion {");
  ("src/bottom_pane/textarea/vim.rs", 61, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimTextObjectScope {");
  ("src/bottom_pane/textarea/vim.rs", 67, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum VimTextObject {");
  ("src/bottom_pane/textarea/vim_commands.rs", 24, "derive", "#[derive(Clone, Debug)]", "pub(crate) enum VimEdit {");
  ("src/bottom_pane/textarea/vim_commands.rs", 31, "derive", "#[derive(Debug, Default)]", "pub(crate) struct VimPersistentState {");
  ("src/bottom_pane/textarea/vim_commands.rs", 37, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct VimEditorEdit {");
  ("src/bottom_pane/textarea/vim_commands.rs", 43, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) enum VimInsertPosition {");
  ("src/bottom_pane/textarea/vim_commands.rs", 53, "derive", "#[derive(Clone, Debug)]", "pub(super) enum VimEditTarget {");
  ("src/bottom_pane/textarea/vim_commands.rs", 73, "derive", "#[derive(Clone, Debug)]", "pub(super) enum VimAction {");
  ("src/bottom_pane/textarea/vim_commands.rs", 102, "derive", "#[derive(Debug, Default)]", "pub(crate) struct VimCommandState {");
  ("src/bottom_pane/textarea/vim_commands.rs", 112, "derive", "#[derive(Debug)]", "struct VimReplaceStep {");
  ("src/bottom_pane/textarea/vim_counts.rs", 20, "derive", "#[derive(Clone, Copy, Debug, Default)]", "pub(crate) struct VimCounts {");
  ("src/bottom_pane/textarea/vim_search.rs", 26, "derive", "#[derive(Debug, Default)]", "pub(super) struct VimSearch {");
  ("src/bottom_pane/textarea/vim_search.rs", 33, "derive", "#[derive(Debug)]", "pub(crate) struct SearchInput {");
  ("src/bottom_pane/textarea.rs", 130, "derive", "#[derive(Debug, Clone)]", "struct TextElement {");
  ("src/bottom_pane/textarea.rs", 136, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct TextElementSnapshot {");
  ("src/bottom_pane/textarea.rs", 151, "derive", "#[derive(Debug)]", "pub(crate) struct TextArea {");
  ("src/bottom_pane/textarea.rs", 184, "derive", "#[derive(Debug, Clone)]", "struct WrapCache {");
  ("src/bottom_pane/textarea.rs", 191, "derive", "#[derive(Debug, Default, Clone, Copy)]", "pub(crate) struct TextAreaState {");
  ("src/bottom_pane/textarea.rs", 205, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "enum KillBufferKind {");
  ("src/bottom_pane/textarea.rs", 606, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "pub fn cursor_pos(&self, area: Rect) -> Option<(u16, u16)> {");
  ("src/bottom_pane/textarea.rs", 2378, "expect", "#[expect(clippy::unwrap_used)]", "fn wrapped_lines(&self, width: u16) -> Ref<'_, Vec<Range<usize>>> {");
  ("src/bottom_pane/textarea.rs", 3899, "cfg_attr", "#[cfg_attr(not(windows), ignore = \"AltGr modifier only applies on Windows\")]", "fn altgr_ctrl_alt_char_inserts_literal() {");
  ("src/bottom_pane/title_setup.rs", 29, "derive", "#[derive(EnumIter, EnumString, Display, Debug, Clone, Copy, Eq, PartialEq, Hash)]", "pub(crate) enum TerminalTitleItem {");
  ("src/bottom_pane/title_setup.rs", 30, "strum", "#[strum(serialize_all = \"kebab-case\")]", "pub(crate) enum TerminalTitleItem {");
  ("src/bottom_pane/title_setup.rs", 35, "strum", "#[strum(to_string = \"project-name\", serialize = \"project\")]", "Project,");
  ("src/bottom_pane/title_setup.rs", 40, "strum", "#[strum(to_string = \"activity\", serialize = \"spinner\")]", "Spinner,");
  ("src/bottom_pane/title_setup.rs", 43, "strum", "#[strum(to_string = \"run-state\", serialize = \"status\")]", "Status,");
  ("src/bottom_pane/title_setup.rs", 48, "strum", "#[strum(to_string = \"thread-title\", serialize = \"thread\")]", "Thread,");
  ("src/bottom_pane/title_setup.rs", 55, "strum", "#[strum(to_string = \"context-used\", serialize = \"context-usage\")]", "ContextUsed,");
  ("src/bottom_pane/title_setup.rs", 74, "strum", "#[strum(to_string = \"thread-id\", serialize = \"session-id\")]", "SessionId,");
  ("src/bottom_pane/title_setup.rs", 81, "strum", "#[strum(to_string = \"model\", serialize = \"model-name\")]", "Model,");
  ("src/bottom_pane/user_verification.rs", 33, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct UserVerificationRequest {");
  ("src/bottom_pane/user_verification.rs", 43, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum UserVerificationDecision {");
  ("src/bottom_pane/user_verification.rs", 49, "derive", "#[derive(Clone)]", "struct UserVerificationOption {");
  ("src/bottom_pane/user_verification.rs", 56, "derive", "#[derive(Clone, Copy)]", "enum UserVerificationState {");
  ("src/bottom_pane/voice_strip.rs", 22, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum VoiceStripPhase {");
  ("src/bottom_pane/voice_strip.rs", 28, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct VoiceStripState {");
  ("src/bottom_pane/warnings_view.rs", 22, "path", "#[path = \"warnings_view_render.rs\"]", "mod render;");
  ("src/branch_summary.rs", 27, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct GitBranchDiffStats {");
  ("src/branch_summary.rs", 39, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct StatusLineGitSummary {");
  ("src/branch_summary.rs", 52, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct StatusLinePullRequest {");
  ("src/branch_summary.rs", 60, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "struct DefaultBranch {");
  ("src/branch_summary.rs", 69, "derive", "#[derive(Deserialize)]", "struct GhPullRequestView {");
  ("src/branch_summary.rs", 76, "derive", "#[derive(Deserialize)]", "struct GhPullRequestApiItem {");
  ("src/branch_summary.rs", 79, "serde", "#[serde(rename = \"html_url\")]", "url: String,");
  ("src/branch_summary.rs", 84, "derive", "#[derive(Deserialize)]", "struct GhRepoView {");
  ("src/branch_summary.rs", 86, "serde", "#[serde(rename = \"nameWithOwner\")]", "name_with_owner: Option<String>,");
  ("src/branch_summary.rs", 91, "derive", "#[derive(Deserialize)]", "struct GhRepoParent {");
  ("src/branch_summary.rs", 93, "serde", "#[serde(rename = \"nameWithOwner\")]", "name_with_owner: String,");
  ("src/branch_summary.rs", 115, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum PullRequestLookup {");
  ("src/chatwidget/backend_banners.rs", 30, "derive", "#[derive(Debug, PartialEq)]", "pub(crate) enum AutomaticModelSwitchReason {");
  ("src/chatwidget/backend_banners.rs", 36, "derive", "#[derive(Debug, PartialEq)]", "pub(crate) struct AutomaticModelSwitch {");
  ("src/chatwidget/backend_banners.rs", 44, "derive", "#[derive(Default)]", "pub(super) struct AutomaticModelSwitchState {");
  ("src/chatwidget/backend_banners.rs", 50, "derive", "#[derive(Default)]", "pub(super) struct BackendBannerState {");
  ("src/chatwidget/clipboard.rs", 12, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ClipboardPasteContext {");
  ("src/chatwidget/compaction.rs", 9, "derive", "#[derive(Debug)]", "pub(super) struct ActiveCompaction {");
  ("src/chatwidget/connectors.rs", 11, "derive", "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]", "pub(crate) struct ConnectorScopeGeneration(u64);");
  ("src/chatwidget/connectors.rs", 14, "derive", "#[derive(Debug, Clone, Default)]", "pub(super) enum ConnectorsCacheState {");
  ("src/chatwidget/connectors.rs", 16, "default", "#[default]", "Uninitialized,");
  ("src/chatwidget/connectors.rs", 23, "derive", "#[derive(Debug, Default)]", "pub(super) struct ConnectorsState {");
  ("src/chatwidget/constructor.rs", 231, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "windows_sandbox_elevated_setup_complete: false,");
  ("src/chatwidget/exec_state.rs", 55, "derive", "#[derive(Clone, Debug)]", "pub(super) struct UnifiedExecWaitStreak {");
  ("src/chatwidget/goal_status.rs", 11, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(super) struct GoalStatusState {");
  ("src/chatwidget/ide_context.rs", 7, "derive", "#[derive(Default)]", "pub(super) struct IdeContextState {");
  ("src/chatwidget/input_queue.rs", 17, "derive", "#[derive(Debug, Default, PartialEq, Eq)]", "pub(super) struct PendingInputPreview {");
  ("src/chatwidget/input_queue.rs", 24, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct InputQueueState {");
  ("src/chatwidget/input_restore.rs", 167, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.windows_sandbox_host == crate::app::WindowsSandboxHost::Local");
  ("src/chatwidget/input_restore.rs", 191, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.windows_sandbox_local_server");
  ("src/chatwidget/input_restore.rs", 198, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.windows_sandbox_host == crate::app::WindowsSandboxHost::Local");
  ("src/chatwidget/input_restore.rs", 204, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if matches!(");
  ("src/chatwidget/interaction.rs", 12, "derive", "#[derive(Debug)]", "pub(crate) enum KeyEventAction {");
  ("src/chatwidget/interrupts.rs", 18, "derive", "#[derive(Debug)]", "pub(crate) enum QueuedInterrupt {");
  ("src/chatwidget/interrupts.rs", 32, "derive", "#[derive(Default)]", "pub(crate) struct InterruptManager {");
  ("src/chatwidget/interrupts.rs", 44, "inline", "#[inline]", "pub(crate) fn is_empty(&self) -> bool {");
  ("src/chatwidget/luna_reserve_return.rs", 13, "derive", "#[derive(Clone, Serialize, Deserialize)]", "pub(super) struct ReserveReturnModel {");
  ("src/chatwidget/mcp_startup.rs", 22, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum McpStartupStatus {");
  ("src/chatwidget/misalignment_policy.rs", 9, "derive", "#[derive(Debug)]", "pub(crate) struct MisalignmentReview {");
  ("src/chatwidget/misalignment_policy.rs", 32, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "pub(crate) enum MisalignmentTurnSource {");
  ("src/chatwidget/model_command.rs", 13, "derive", "#[derive(Default)]", "struct ModelCommandArgs {");
  ("src/chatwidget/notifications.rs", 29, "derive", "#[derive(Debug)]", "pub(crate) enum Notification {");
  ("src/chatwidget/permission_popups.rs", 46, "cfg", "#[cfg(target_os = \"windows\")]", "let windows_sandbox_level = self.windows_sandbox_config.level();");
  ("src/chatwidget/permission_popups.rs", 48, "cfg", "#[cfg(target_os = \"windows\")]", "let windows_degraded_sandbox_enabled =");
  ("src/chatwidget/permission_popups.rs", 53, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let windows_degraded_sandbox_enabled = false;");
  ("src/chatwidget/permission_popups.rs", 341, "cfg", "#[cfg(target_os = \"windows\")]", "if preset.id == \"auto\"");
  ("src/chatwidget/permission_popups.rs", 367, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/permission_shortcuts.rs", 79, "cfg", "#[cfg(target_os = \"windows\")]", "if preset.id == \"auto\"");
  ("src/chatwidget/pets.rs", 13, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) struct ConfiguredPetLoadGeneration(u64);");
  ("src/chatwidget/pets.rs", 260, "cfg", "#[cfg(not(test))]", "crate::pets::detect_pet_image_support()");
  ("src/chatwidget/pets.rs", 327, "cfg", "#[cfg(not(test))]", "fn apply_ambient_pet_image_support_override_for_tests(&mut self) {}");
  ("src/chatwidget/plugin_catalog.rs", 84, "derive", "#[derive(Debug, Clone)]", "struct PreferredLocalPluginSource {");
  ("src/chatwidget/plugin_catalog.rs", 92, "derive", "#[derive(Debug, Clone, Copy)]", "enum MarketplaceProduct {");
  ("src/chatwidget/plugin_catalog.rs", 160, "derive", "#[derive(Debug, Clone, Copy)]", "struct RemoteMarketplaceSection {");
  ("src/chatwidget/plugins.rs", 53, "derive", "#[derive(Debug, Clone, Default)]", "pub(super) struct PluginListFetchState {");
  ("src/chatwidget/plugins.rs", 61, "derive", "#[derive(Debug, Clone)]", "pub(super) struct PluginInstallAuthFlowState {");
  ("src/chatwidget/plugins.rs", 67, "derive", "#[derive(Debug, Clone, Default)]", "pub(super) enum PluginsCacheState {");
  ("src/chatwidget/plugins.rs", 69, "default", "#[default]", "Uninitialized,");
  ("src/chatwidget/questions.rs", 8, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum RecoveredAnswers {");
  ("src/chatwidget/quick_dials.rs", 28, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum QuickDialPickerMode {");
  ("src/chatwidget/quick_dials.rs", 35, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum QuickDialEditorTarget {");
  ("src/chatwidget/rate_limits.rs", 25, "derive", "#[derive(Default)]", "pub(super) struct RateLimitWarningState {");
  ("src/chatwidget/rate_limits.rs", 150, "derive", "#[derive(Default)]", "pub(super) enum RateLimitSwitchPromptState {");
  ("src/chatwidget/rate_limits.rs", 152, "default", "#[default]", "Idle,");
  ("src/chatwidget/rate_limits.rs", 162, "derive", "#[derive(Debug)]", "pub(super) enum RateLimitErrorKind {");
  ("src/chatwidget/rate_limits.rs", 194, "derive", "#[derive(Clone, Copy)]", "pub(super) enum RateLimitSnapshotSource {");
  ("src/chatwidget/read_only.rs", 7, "derive", "#[derive(Clone, Copy)]", "pub(super) enum BlockedThreadView<'a> {");
  ("src/chatwidget/read_only.rs", 13, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ReadOnlyThread {");
  ("src/chatwidget/realtime/failure_metrics.rs", 8, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum RealtimeFailureCause {");
  ("src/chatwidget/realtime/session_lock.rs", 14, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum State {");
  ("src/chatwidget/realtime.rs", 47, "path", "#[path = \"realtime_navigation.rs\"]", "mod navigation;");
  ("src/chatwidget/realtime.rs", 75, "derive", "#[derive(Clone)]", "struct PendingRealtimeSpeech {");
  ("src/chatwidget/realtime.rs", 85, "derive", "#[derive(Clone)]", "pub(crate) struct RealtimeTranscriptRecord {");
  ("src/chatwidget/realtime.rs", 93, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum PendingSpeechState {");
  ("src/chatwidget/realtime.rs", 106, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(super) enum RealtimeConversationPhase {");
  ("src/chatwidget/realtime.rs", 108, "default", "#[default]", "Inactive,");
  ("src/chatwidget/realtime.rs", 115, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(super) enum RealtimeEnd {");
  ("src/chatwidget/realtime.rs", 117, "default", "#[default]", "Pending,");
  ("src/chatwidget/realtime.rs", 123, "derive", "#[derive(Default, PartialEq, Eq)]", "enum SleepStop {");
  ("src/chatwidget/realtime.rs", 125, "default", "#[default]", "Waiting,");
  ("src/chatwidget/realtime.rs", 131, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) enum RealtimeAgentItemOrigin {");
  ("src/chatwidget/realtime.rs", 142, "derive", "#[derive(Clone, Copy, Debug)]", "enum RealtimeTurnOrigin {");
  ("src/chatwidget/realtime.rs", 153, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "enum StartupRetry {");
  ("src/chatwidget/realtime.rs", 155, "default", "#[default]", "Available,");
  ("src/chatwidget/realtime.rs", 161, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum LiveAttachment {");
  ("src/chatwidget/realtime.rs", 167, "derive", "#[derive(Default)]", "pub(super) struct RealtimeConversationUiState {");
  ("src/chatwidget/realtime.rs", 175, "cfg", "#[cfg(target_os = \"linux\")]", "sleep_session: Option<crate::system_sleep::VoiceSession>,");
  ("src/chatwidget/realtime.rs", 390, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/chatwidget/realtime.rs", 438, "cfg", "#[cfg(target_os = \"linux\")]", "self.realtime_conversation.sleep_session.take();");
  ("src/chatwidget/realtime.rs", 474, "cfg", "#[cfg(target_os = \"linux\")]", "if !system_sleep {");
  ("src/chatwidget/realtime.rs", 2106, "cfg", "#[cfg(target_os = \"linux\")]", "self.realtime_conversation.sleep_session.take();");
  ("src/chatwidget/realtime_split_flap.rs", 27, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(super) struct VoiceAmplitudeHistory([usize; 4]);");
  ("src/chatwidget/realtime_split_flap.rs", 37, "derive", "#[derive(Debug)]", "pub(super) struct SplitFlapTranscriptCell {");
  ("src/chatwidget/reasoning_shortcuts.rs", 27, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum ReasoningShortcutDirection {");
  ("src/chatwidget/replay.rs", 13, "derive", "#[derive(Default)]", "pub(crate) struct CloudReplayCorrections {");
  ("src/chatwidget/reset_credits.rs", 8, "derive", "#[derive(Debug, Eq, PartialEq)]", "pub(super) struct ResetCreditOption {");
  ("src/chatwidget/review.rs", 6, "derive", "#[derive(Debug, Default)]", "pub(super) struct ReviewState {");
  ("src/chatwidget/safety_buffering.rs", 31, "derive", "#[derive(Debug)]", "struct ActiveSafetyBuffering {");
  ("src/chatwidget/safety_buffering.rs", 38, "derive", "#[derive(Debug, Default)]", "pub(super) struct SafetyBufferingState {");
  ("src/chatwidget/safety_recourse/metadata.rs", 7, "derive", "#[derive(Clone, Copy, Deserialize, Eq, PartialEq)]", "pub(super) enum Domain {");
  ("src/chatwidget/safety_recourse/metadata.rs", 8, "serde", "#[serde(rename_all = \"snake_case\")]", "pub(super) enum Domain {");
  ("src/chatwidget/safety_recourse/metadata.rs", 14, "derive", "#[derive(Deserialize)]", "struct Block {");
  ("src/chatwidget/safety_recourse/metadata.rs", 15, "serde", "#[serde(deny_unknown_fields)]", "struct Block {");
  ("src/chatwidget/safety_recourse/metadata.rs", 22, "derive", "#[derive(Deserialize)]", "struct WireResult {");
  ("src/chatwidget/safety_recourse/metadata.rs", 23, "serde", "#[serde(deny_unknown_fields)]", "struct WireResult {");
  ("src/chatwidget/safety_recourse/metadata.rs", 33, "derive", "#[derive(Deserialize)]", "struct SourceMessage {");
  ("src/chatwidget/safety_recourse/metadata.rs", 34, "serde", "#[serde(deny_unknown_fields)]", "struct SourceMessage {");
  ("src/chatwidget/safety_recourse/metadata.rs", 41, "derive", "#[derive(Deserialize)]", "struct Suggestion {");
  ("src/chatwidget/safety_recourse/metadata.rs", 42, "serde", "#[serde(deny_unknown_fields)]", "struct Suggestion {");
  ("src/chatwidget/session_flow.rs", 182, "cfg", "#[cfg(target_os = \"windows\")]", "if self.windows_sandbox_local_server");
  ("src/chatwidget/session_model_selection.rs", 16, "derive", "#[derive(Debug)]", "pub(crate) enum AstraModelPickerAction {");
  ("src/chatwidget/settings.rs", 104, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "pub(crate) fn set_permission_profile_from_session_snapshot(");
  ("src/chatwidget/settings.rs", 141, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "pub(crate) fn set_windows_sandbox_mode(&mut self, mode: Option<WindowsSandboxSetupMode>) {");
  ("src/chatwidget/settings.rs", 144, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/settings.rs", 152, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "pub(crate) fn set_feature_enabled(&mut self, feature: Feature, enabled: bool) -> bool {");
  ("src/chatwidget/settings.rs", 255, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "pub(crate) fn model_catalog(&self) -> Arc<ModelCatalog> {");
  ("src/chatwidget/settings.rs", 731, "cfg", "#[cfg(target_os = \"windows\")]", "if self.windows_sandbox_local_server");
  ("src/chatwidget/skills.rs", 347, "derive", "#[derive(Default)]", "pub(crate) struct ToolMentions {");
  ("src/chatwidget/slash_command_args.rs", 7, "derive", "#[derive(Debug, Default, PartialEq, Eq)]", "pub(super) struct ParsedCommandArgs {");
  ("src/chatwidget/slash_command_args.rs", 13, "derive", "#[derive(Debug, PartialEq, Eq)]", "struct NamedArgument {");
  ("src/chatwidget/slash_command_args.rs", 19, "derive", "#[derive(Debug, PartialEq, Eq)]", "enum NamedArgumentValue {");
  ("src/chatwidget/slash_dispatch.rs", 22, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum SlashCommandDispatchSource {");
  ("src/chatwidget/slash_dispatch.rs", 584, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/slash_dispatch.rs", 625, "cfg", "#[cfg(not(target_os = \"windows\"))]", "{");
  ("src/chatwidget/slash_dispatch.rs", 1439, "cfg", "#[cfg(target_os = \"windows\")]", "let allow_elevate_sandbox = {");
  ("src/chatwidget/slash_dispatch.rs", 1449, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let allow_elevate_sandbox = false;");
  ("src/chatwidget/startup_submission.rs", 13, "derive", "#[derive(Clone, Copy, Debug, PartialEq)]", "enum SubmissionTarget {");
  ("src/chatwidget/startup_submission.rs", 21, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(super) struct StartupSubmission {");
  ("src/chatwidget/startup_submission.rs", 101, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.windows_sandbox_host == crate::app::WindowsSandboxHost::Local");
  ("src/chatwidget/status_state.rs", 6, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(super) struct StatusIndicatorState {");
  ("src/chatwidget/status_state.rs", 32, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(super) enum TerminalTitleStatusKind {");
  ("src/chatwidget/status_state.rs", 36, "default", "#[default]", "Thinking,");
  ("src/chatwidget/status_state.rs", 40, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(super) struct PendingGuardianReviewStatus {");
  ("src/chatwidget/status_state.rs", 45, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "struct PendingGuardianReviewStatusEntry {");
  ("src/chatwidget/status_state.rs", 112, "derive", "#[derive(Debug)]", "pub(super) struct StatusState {");
  ("src/chatwidget/status_surface_commands.rs", 10, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(super) struct StatusSurfaceOverrides {");
  ("src/chatwidget/status_surface_commands.rs", 17, "derive", "#[derive(Debug, PartialEq, Eq)]", "struct StatusLineCommand {");
  ("src/chatwidget/status_surfaces.rs", 46, "derive", "#[derive(Debug)]", "#[derive(Debug)]");
  ("src/chatwidget/status_surfaces.rs", 104, "derive", "#[derive(Clone, Debug)]", "pub(super) struct CachedProjectRootName {");
  ("src/chatwidget/status_view/navigation.rs", 9, "derive", "#[derive(Default)]", "pub(super) struct Viewport {");
  ("src/chatwidget/statusline_reader/resource.rs", 7, "derive", "#[derive(Debug, PartialEq, Eq, thiserror::Error)]", "pub(super) enum ReadIssue {");
  ("src/chatwidget/statusline_reader/resource.rs", 9, "error", "#[error(\"timed out after 5 seconds\")]", "TimedOut,");
  ("src/chatwidget/statusline_reader/resource.rs", 11, "error", "#[error(\"failed in transport\")]", "Transport,");
  ("src/chatwidget/statusline_reader/resource.rs", 13, "error", "#[error(\"was rejected with code {0}\")]", "Rejected(i64),");
  ("src/chatwidget/statusline_reader/resource.rs", 15, "error", "#[error(\"returned an invalid app-server response\")]", "Response,");
  ("src/chatwidget/statusline_reader/resource.rs", 17, "error", "#[error(\"expected exactly one text resource\")]", "Envelope,");
  ("src/chatwidget/statusline_reader/resource.rs", 19, "error", "#[error(\"resource URI differs from the advertised URI\")]", "Uri,");
  ("src/chatwidget/statusline_reader/resource.rs", 21, "error", "#[error(\"expected application/json on the resource\")]", "Mime,");
  ("src/chatwidget/statusline_reader/resource.rs", 23, "error", "#[error(\"resource text is not a valid, bounded UI tree\")]", "Tree,");
  ("src/chatwidget/statusline_reader/resource.rs", 37, "derive", "#[derive(Debug, thiserror::Error)]", "pub(super) enum Failure {");
  ("src/chatwidget/statusline_reader/resource.rs", 39, "error", "#[error(\"The selected provider is unavailable.\")]", "LookupUnavailable,");
  ("src/chatwidget/statusline_reader/resource.rs", 41, "error", "#[error(\"The selected provider lookup timed out.\")]", "LookupTimedOut,");
  ("src/chatwidget/statusline_reader/resource.rs", 43, "error", "#[error(\"The displayed thread could not supply its current status line state.\")]", "Snapshot,");
  ("src/chatwidget/statusline_reader/resource.rs", 45, "error", "#[error(\"Resource read: {0}.\")]", "Read(#[from] ReadIssue),");
  ("src/chatwidget/statusline_reader/resource.rs", 46, "from", "#[from]", "}");
  ("src/chatwidget/statusline_reader.rs", 45, "derive", "#[derive(Clone)]", "struct Snapshot {");
  ("src/chatwidget/statusline_reader.rs", 68, "derive", "#[derive(Debug)]", "pub(crate) struct StatuslineReadEvent {");
  ("src/chatwidget/statusline_reader.rs", 74, "derive", "#[derive(derive_more::Debug)]", "enum ReadStep {");
  ("src/chatwidget/statusline_reader.rs", 77, "debug", "#[debug(\"Finished(..)\")]", "Finished(BackendId, Result<UiTree, Failure>),");
  ("src/chatwidget/statusline_state/account.rs", 8, "derive", "#[derive(Serialize)]", "pub(super) struct Account {");
  ("src/chatwidget/statusline_state/account.rs", 12, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "workspace: Option<Workspace>,");
  ("src/chatwidget/statusline_state/account.rs", 17, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state/account.rs", 27, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state/usage.rs", 7, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state/usage.rs", 15, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "total: Option<Counts>,");
  ("src/chatwidget/statusline_state/usage.rs", 17, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "cost: Option<Cost>,");
  ("src/chatwidget/statusline_state/usage.rs", 21, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state/usage.rs", 28, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "total_cost_usd: Option<f64>,");
  ("src/chatwidget/statusline_state/usage.rs", 30, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "total_credits: Option<f64>,");
  ("src/chatwidget/statusline_state/usage.rs", 34, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state/usage.rs", 41, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "context_window_size: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 44, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "used_tokens: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 47, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "used_percentage: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 52, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 26, "derive", "#[derive(Serialize)]", "pub(crate) struct StatuslineState {");
  ("src/chatwidget/statusline_state.rs", 35, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 49, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 58, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "profile: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 63, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 77, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "approval: Option<StatuslineStateApproval>,");
  ("src/chatwidget/statusline_state.rs", 80, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "permissions: Option<StatuslineStatePermissions>,");
  ("src/chatwidget/statusline_state.rs", 85, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 96, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 106, "derive", "#[derive(Serialize, Display)]", "test,");
  ("src/chatwidget/statusline_state.rs", 107, "serde", "#[serde(rename_all = \"lowercase\")]", "test,");
  ("src/chatwidget/statusline_state.rs", 121, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 128, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "access_program: Option<CyberAccessProgram>,");
  ("src/chatwidget/statusline_state.rs", 132, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "id: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 135, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "reasoning_level: Option<ReasoningEffort>,");
  ("src/chatwidget/statusline_state.rs", 138, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "service_tier: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 140, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "service_tier_display_name: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 144, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 155, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 156, "serde", "#[serde(rename_all = \"kebab-case\")]", "test,");
  ("src/chatwidget/statusline_state.rs", 169, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 170, "serde", "#[serde(rename_all = \"kebab-case\")]", "test,");
  ("src/chatwidget/statusline_state.rs", 181, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 189, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "profile_id: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 192, "serde", "#[serde(flatten)]", "enforcement: StatuslineStateEnforcement,");
  ("src/chatwidget/statusline_state.rs", 196, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 197, "serde", "#[serde(tag = \"type\", rename_all = \"lowercase\")]", "test,");
  ("src/chatwidget/statusline_state.rs", 216, "derive", "#[derive(Serialize)]", "test,");
  ("src/chatwidget/statusline_state.rs", 217, "serde", "#[serde(tag = \"type\", rename_all = \"lowercase\")]", "test,");
  ("src/chatwidget/streaming.rs", 866, "inline", "#[inline]", "pub(super) fn defer_or_handle<T>(");
  ("src/chatwidget/streaming.rs", 892, "inline", "#[inline]", "pub(super) fn handle_streaming_delta(&mut self, delta: String) {");
  ("src/chatwidget/thread_usage.rs", 16, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum ThreadUsageOutcome {");
  ("src/chatwidget/thread_usage.rs", 33, "derive", "#[derive(Debug, Default)]", "struct SelectedThreadUsage {");
  ("src/chatwidget/thread_usage.rs", 39, "derive", "#[derive(Debug, Default)]", "pub(super) struct ThreadUsageState {");
  ("src/chatwidget/transcript.rs", 9, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) struct ActiveCellLayoutCacheKey {");
  ("src/chatwidget/transcript.rs", 22, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) struct ActiveCellLayoutCache {");
  ("src/chatwidget/transcript.rs", 39, "derive", "#[derive(Default)]", "pub(super) struct TranscriptState {");
  ("src/chatwidget/turn_lifecycle.rs", 12, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(super) enum SteerHint {");
  ("src/chatwidget/turn_lifecycle.rs", 19, "derive", "#[derive(Debug)]", "pub(super) struct QuestionTurn {");
  ("src/chatwidget/turn_lifecycle.rs", 26, "derive", "#[derive(Debug)]", "pub(super) struct TurnLifecycleState {");
  ("src/chatwidget/usage_notice.rs", 32, "derive", "#[derive(Default)]", "pub(super) struct UsageNoticeState {");
  ("src/chatwidget/user_messages.rs", 35, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct UserMessage {");
  ("src/chatwidget/user_messages.rs", 49, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(super) enum UserMessageHistoryRecord {");
  ("src/chatwidget/user_messages.rs", 55, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(super) struct UserMessageHistoryOverride {");
  ("src/chatwidget/user_messages.rs", 61, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum ShellEscapePolicy {");
  ("src/chatwidget/user_messages.rs", 67, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum UserMessageSource {");
  ("src/chatwidget/user_messages.rs", 79, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(super) enum MessageDelivery {");
  ("src/chatwidget/user_messages.rs", 103, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(super) struct QueuedUserMessage {");
  ("src/chatwidget/user_messages.rs", 190, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum QueueDrain {");
  ("src/chatwidget/user_messages.rs", 196, "derive", "#[derive(Debug, Clone, PartialEq, Default)]", "pub(super) struct ThreadComposerState {");
  ("src/chatwidget/user_messages.rs", 219, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct ThreadInputState {");
  ("src/chatwidget/user_messages.rs", 253, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) struct ThreadInputStateRestoreMode {");
  ("src/chatwidget/user_messages.rs", 349, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct PendingSteer {");
  ("src/chatwidget/user_messages.rs", 728, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct UserMessageDisplay {");
  ("src/chatwidget/user_messages.rs", 745, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum MentionProjection {");
  ("src/chatwidget/user_messages.rs", 1057, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(super) struct PendingSteerCompareKey {");
  ("src/chatwidget/warnings.rs", 17, "derive", "#[derive(Default)]", "pub(crate) struct WarningDisplayState {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 4, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "use crate::render::renderable::ColumnRenderable;");
  ("src/chatwidget/windows_sandbox_prompts.rs", 8, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(super) fn elevated_windows_sandbox_setup_required(&self) -> bool {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 15, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) fn open_windows_sandbox_enable_prompt(");
  ("src/chatwidget/windows_sandbox_prompts.rs", 132, "cfg", "#[cfg(all(not(target_os = \"windows\"), not(test)))]", "pub(crate) fn open_windows_sandbox_enable_prompt(");
  ("src/chatwidget/windows_sandbox_prompts.rs", 140, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) fn open_windows_sandbox_fallback_prompt(");
  ("src/chatwidget/windows_sandbox_prompts.rs", 266, "cfg", "#[cfg(all(not(target_os = \"windows\"), not(test)))]", "pub(crate) fn open_windows_sandbox_fallback_prompt(");
  ("src/chatwidget/windows_sandbox_prompts.rs", 274, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) fn maybe_prompt_windows_sandbox_enable(&mut self, show_now: bool) {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 293, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) fn show_windows_sandbox_setup_status(&mut self) {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 314, "cfg", "#[cfg(not(any(target_os = \"windows\", test)))]", "pub(crate) fn show_windows_sandbox_setup_status(&mut self) {}");
  ("src/chatwidget/windows_sandbox_prompts.rs", 315, "allow", "#[allow(dead_code)]", "pub(crate) fn show_windows_sandbox_setup_status(&mut self) {}");
  ("src/chatwidget/windows_sandbox_prompts.rs", 318, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) fn clear_windows_sandbox_setup_status(&mut self) {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 326, "cfg", "#[cfg(not(any(target_os = \"windows\", test)))]", "pub(crate) fn clear_windows_sandbox_setup_status(&mut self) {}");
  ("src/chatwidget.rs", 142, "cfg", "#[cfg(target_os = \"windows\")]", "use codex_protocol::config_types::WindowsSandboxLevel;");
  ("src/chatwidget.rs", 464, "path", "#[path = \"recap/mod.rs\"]", "pub(crate) mod year_recap;");
  ("src/chatwidget.rs", 528, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum ExternalEditorState {");
  ("src/chatwidget.rs", 530, "default", "#[default]", "Closed,");
  ("src/chatwidget.rs", 629, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(crate) windows_sandbox_elevated_setup_complete: bool,");
  ("src/chatwidget.rs", 897, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "enum CodexOpTarget {");
  ("src/chatwidget.rs", 907, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) struct ActiveCellTranscriptKey {");
  ("src/chatwidget.rs", 930, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum InterruptedTurnNoticeMode {");
  ("src/chatwidget.rs", 932, "default", "#[default]", "Default,");
  ("src/chatwidget.rs", 937, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ReplayKind {");
  ("src/chatwidget.rs", 943, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum SessionConfiguredDisplay {");
  ("src/chatwidget.rs", 951, "derive", "#[derive(Debug, Clone, Copy, Eq, PartialEq)]", "pub(crate) enum TurnAbortReason {");
  ("src/chatwidget.rs", 957, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum ThreadItemRenderSource {");
  ("src/chatwidget.rs", 1165, "cfg", "#[cfg(target_os = \"windows\")]", "let include_windows_sandbox_log =");
  ("src/chatwidget.rs", 1171, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let include_windows_sandbox_log = false;");
  ("src/cli.rs", 10, "derive", "#[derive(Clone, Debug)]", "pub struct InitialApprovalPreset {");
  ("src/cli.rs", 16, "derive", "#[derive(Parser, Clone, Debug)]", "pub struct Cli {");
  ("src/cli.rs", 17, "command", "#[command(version)]", "pub struct Cli {");
  ("src/cli.rs", 20, "clap", "#[clap(skip)]", "pub daemon_cli_executable: Option<AbsolutePathBuf>,");
  ("src/cli.rs", 23, "clap", "#[clap(skip)]", "pub(crate) terminal_resume: Option<crate::terminal_resume::Launch>,");
  ("src/cli.rs", 27, "arg", "#[arg(value_name = \"PROMPT\", value_hint = clap::ValueHint::Other)]", "pub prompt: Option<String>,");
  ("src/cli.rs", 31, "arg", "#[arg(long = \"strict-config\", default_value_t = false)]", "pub strict_config: bool,");
  ("src/cli.rs", 36, "clap", "#[clap(skip)]", "pub resume_picker: bool,");
  ("src/cli.rs", 39, "clap", "#[clap(skip)]", "pub resume_last: bool,");
  ("src/cli.rs", 44, "clap", "#[clap(skip)]", "pub resume_session_id: Option<String>,");
  ("src/cli.rs", 48, "clap", "#[clap(skip)]", "pub initial_approval_preset: Option<InitialApprovalPreset>,");
  ("src/cli.rs", 52, "clap", "#[clap(skip)]", "pub resume_show_all: bool,");
  ("src/cli.rs", 56, "clap", "#[clap(skip)]", "pub resume_include_non_interactive: bool,");
  ("src/cli.rs", 60, "clap", "#[clap(skip)]", "pub agents_overview: bool,");
  ("src/cli.rs", 65, "clap", "#[clap(skip)]", "pub fork_picker: bool,");
  ("src/cli.rs", 68, "clap", "#[clap(skip)]", "pub fork_last: bool,");
  ("src/cli.rs", 73, "clap", "#[clap(skip)]", "pub fork_session_id: Option<String>,");
  ("src/cli.rs", 77, "clap", "#[clap(skip)]", "pub fork_show_all: bool,");
  ("src/cli.rs", 80, "clap", "#[clap(flatten)]", "pub cloud: codex_utils_cli::CloudOptions,");
  ("src/cli.rs", 83, "clap", "#[clap(flatten)]", "pub shared: TuiSharedCliOptions,");
  ("src/cli.rs", 87, "arg", "#[arg(long = \"ask-for-approval\", short = 'a')]", "pub approval_policy: Option<ApprovalModeCliArg>,");
  ("src/cli.rs", 91, "arg", "#[arg(long = \"search\", default_value_t = false)]", "pub web_search: bool,");
  ("src/cli.rs", 97, "arg", "#[arg(long = \"no-alt-screen\", default_value_t = false)]", "pub no_alt_screen: bool,");
  ("src/cli.rs", 101, "arg", "#[arg(long)]", "pub no_daemon: bool,");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

let embodied_default_variants =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "default"
      then Some (A.default_variant_name target)
      else None)
    embodied_entries

(* Values of [key = "value"] directives in an attribute's
   directive list, in source order (strum to_string /
   serialize, arg long). *)
let directive_values attr key =
  let prefix = key ^ " =" in
  List.filter_map
    (fun directive ->
      let directive = A.trim directive in
      if A.starts_with prefix directive then
        let rest =
          A.trim
            (String.sub directive (String.length prefix)
               (String.length directive - String.length prefix))
        in
        Some (A.unquote rest)
      else None)
    (match A.classify attr with
     | A.Strum_directives ds | A.Clap_directives ds
     | A.Arg_directives ds | A.Command_directives ds
     | A.Serde_directives ds ->
         ds
     | _ -> [])

(* strum: variant -> canonical Display id (to_string), and
   variant -> each serialize alias accepted by EnumString
   parsing.  serialize_all = "kebab_case" (status line) /
   "kebab-case" (title) supplies the id of variants with
   no explicit to_string, as pinned in codex_status_items
   / codex_statusline. *)
let strum_canonical_ids =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "strum" then None
      else
        match directive_values attr "to_string" with
        | id :: _ -> Some (A.default_variant_name target, id)
        | [] -> None)
    embodied_entries

let strum_serialize_aliases =
  List.concat_map
    (fun (_, _, head, attr, target) ->
      if head <> "strum" then []
      else
        List.map
          (fun alias -> (A.default_variant_name target, alias))
          (directive_values attr "serialize"))
    embodied_entries

(* Field name from a clap/arg target line
   ("pub(crate) name: Type," -> "name"). *)
let field_name target =
  match String.index_opt target ':' with
  | None -> A.trim target
  | Some colon ->
      let before = String.sub target 0 colon in
      let words =
        List.filter
          (fun w -> w <> "")
          (String.split_on_char ' ' (A.trim before))
      in
      (match List.rev words with
       | name :: _ -> name
       | [] -> A.trim target)

let clap_fields directive =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head = "clap"
         && (match A.classify attr with
             | A.Clap_directives ds -> List.mem directive ds
             | _ -> false)
      then Some (field_name target)
      else None)
    embodied_entries

(* arg long names: explicit long = "name", or a bare long
   flag deriving the name from the field (no_daemon ->
   no-daemon), exactly as clap derive does. *)
let arg_long_names =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "arg" then None
      else
        match directive_values attr "long" with
        | name :: _ -> Some name
        | [] ->
            (match A.classify attr with
             | A.Arg_directives ds when List.mem "long" ds ->
                 Some
                   (String.map
                      (fun c -> if c = '_' then '-' else c)
                      (field_name target))
             | _ -> None))
    embodied_entries

let attribute_app_event_cli_pin =
  List.length embodied_entries = 700
  && count_head "derive" = 431 && count_head "cfg" = 63 && count_head "serde" = 60 && count_head "error" = 27 && count_head "default" = 27 && count_head "allow" = 17 && count_head "cfg_attr" = 16 && count_head "strum" = 16 && count_head "clap" = 15 && count_head "path" = 9 && count_head "arg" = 6 && count_head "inline" = 5 && count_head "expect" = 4 && count_head "debug" = 2 && count_head "from" = 1 && count_head "command" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && A.classify "#[strum(to_string = \"model\", serialize = \"model-name\")]"
     = A.Strum_directives
         [ "to_string = \"model\""; "serialize = \"model-name\"" ]
  && A.classify "#[clap(skip)]" = A.Clap_directives [ "skip" ]
  && A.classify "#[clap(flatten)]"
     = A.Clap_directives [ "flatten" ]
  && A.classify "#[arg(long)]" = A.Arg_directives [ "long" ]
  && A.classify "#[command(version)]"
     = A.Command_directives [ "version" ]
  && A.classify "#[inline]" = A.Inline_hint None
  && A.classify "#[from]" = A.From_conversion
  && embodied_default_variants
     = [ "Server"; "ResolvedConfig"; "Config"; "Unclaimed"; "Inline"; "Dismissible"; "Inline"; "AboveComposer"; "None"; "Untouched"; "Unarmed"; "Wrapped"; "Immediate"; "Terminal"; "AutoVisible"; "Columns"; "List"; "Uninitialized"; "Uninitialized"; "Idle"; "Inactive"; "Pending"; "Waiting"; "Available"; "Thinking"; "Closed"; "Default" ]
  && strum_canonical_ids
     = [ ("ModelName", "model"); ("ProjectRoot", "project-name"); ("Status", "run-state"); ("ApprovalMode", "approval-mode"); ("ContextUsed", "context-used"); ("SessionId", "thread-id"); ("Provider", "provider"); ("Project", "project-name"); ("Spinner", "activity"); ("Status", "run-state"); ("Thread", "thread-title"); ("ContextUsed", "context-used"); ("SessionId", "thread-id"); ("Model", "model") ]
  && strum_serialize_aliases
     = [ ("ModelName", "model-name"); ("ProjectRoot", "project"); ("ProjectRoot", "project-root"); ("Status", "status"); ("ApprovalMode", "approval"); ("ContextUsed", "context-usage"); ("SessionId", "session-id"); ("Provider", "model-provider"); ("Project", "project"); ("Spinner", "spinner"); ("Status", "status"); ("Thread", "thread"); ("ContextUsed", "context-usage"); ("SessionId", "session-id"); ("Model", "model-name") ]
  && clap_fields "skip"
     = [ "daemon_cli_executable"; "terminal_resume"; "resume_picker"; "resume_last"; "resume_session_id"; "initial_approval_preset"; "resume_show_all"; "resume_include_non_interactive"; "agents_overview"; "fork_picker"; "fork_last"; "fork_session_id"; "fork_show_all" ]
  && clap_fields "flatten"
     = [ "cloud"; "shared" ]
  && arg_long_names
     = [ "strict-config"; "ask-for-approval"; "search"; "no-alt-screen"; "no-daemon" ]
