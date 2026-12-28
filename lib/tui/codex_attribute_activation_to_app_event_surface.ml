(* Attribute semantics surface: first embodied chunk of
   the attribute-occurrence census (completeness deepening
   round thirty-nine).  Upstream codex-rs/tui at 52baeae:
   the first 350 production-semantic attribute occurrences
   in path order (activation_key_guard.rs derive ..
   app_event.rs), where production-semantic means a
   non-test file, a non-test-harness head, and not a pure
   test gate (cfg(test) / cfg(all(test, ..)) /
   cfg_attr(test, ..) / path to a test file).  Each entry
   carries source, line, head, full attribute text
   (whitespace-collapsed) and target line; the effect
   classifier, cfg evaluator and directive splitters below
   give every embodied attribute its semantic effect
   (cfg gating, derive trait set, serde directives, path
   redirect, default variant, error/debug format,
   must_use, lint allow/expect, rustfmt skip).
   ococ overlap: registry only, no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/activation_key_guard.rs", 21, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct ActivationKeyGuard {");
  ("src/analytics/activity_chart.rs", 24, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum TokenActivityView {");
  ("src/analytics/chats.rs", 35, "derive", "#[derive(Default)]", "pub(super) struct Chats {");
  ("src/analytics/controls.rs", 20, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum Control {");
  ("src/analytics/models.rs", 6, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum AccountKind {");
  ("src/analytics/models.rs", 38, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum AccountAnalyticsReport {");
  ("src/analytics/models.rs", 47, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum AccountAnalyticsGrouping {");
  ("src/analytics/models.rs", 70, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum AccountAnalyticsUnit {");
  ("src/analytics/models.rs", 78, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct AccountAnalyticsHistory {");
  ("src/analytics/models.rs", 86, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct AccountAnalyticsDay {");
  ("src/analytics/models.rs", 95, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct AccountAnalyticsValue {");
  ("src/analytics/plot/layout.rs", 5, "derive", "#[derive(Clone, Copy)]", "pub(super) struct Layout {");
  ("src/analytics/plot/painting.rs", 14, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Band {");
  ("src/analytics/plot.rs", 81, "derive", "#[derive(Default)]", "pub(super) struct Chart {");
  ("src/analytics/report_data.rs", 9, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsData {");
  ("src/analytics/report_data.rs", 18, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsSeries {");
  ("src/analytics/report_data.rs", 25, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsRecord {");
  ("src/analytics/report_data.rs", 43, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct PremiumUsage {");
  ("src/analytics/report_data.rs", 49, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct UsageAttribution {");
  ("src/analytics/report_data.rs", 59, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsCount {");
  ("src/analytics/report_data.rs", 65, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsModel {");
  ("src/analytics/report_data.rs", 80, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsTokenGroup {");
  ("src/analytics/report_data.rs", 91, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsClient {");
  ("src/analytics/report_data.rs", 98, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct AnalyticsTool {");
  ("src/analytics/sections.rs", 10, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum Section {");
  ("src/analytics/sections.rs", 76, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum RangeGroup {");
  ("src/analytics/tasks.rs", 33, "derive", "#[derive(Default)]", "pub(super) struct Chats {");
  ("src/analytics.rs", 19, "path", "#[path = \"analytics/test_fixtures.rs\"]", "mod fixture;");
  ("src/analytics.rs", 36, "path", "#[path = \"analytics/test_support.rs\"]", "mod test_support;");
  ("src/app/agent_center/dot_rows.rs", 6, "derive", "#[derive(Clone)]", "pub(in crate::app) struct DotRow {");
  ("src/app/agent_navigation.rs", 43, "derive", "#[derive(Debug, Default)]", "pub(crate) struct AgentNavigationState {");
  ("src/app/agent_navigation.rs", 67, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum AgentNavigationDirection {");
  ("src/app/agent_navigation.rs", 75, "derive", "#[derive(Clone, Copy)]", "pub(super) enum AgentPickerThreadVisibility {");
  ("src/app/agent_navigation.rs", 91, "derive", "#[derive(Debug)]", "pub(super) struct AgentPickerRefreshState {");
  ("src/app/agent_status_feed.rs", 22, "derive", "#[derive(Debug)]", "pub(super) struct AgentStatusHistoryCell {");
  ("src/app/agent_status_feed.rs", 66, "derive", "#[derive(Debug)]", "pub(super) struct AgentStatusThreadPreview {");
  ("src/app/agents_overview.rs", 5, "path", "#[path = \"agents_overview_new.rs\"]", "mod new;");
  ("src/app/agents_overview.rs", 9, "path", "#[path = \"agents_overview_errors.rs\"]", "mod errors;");
  ("src/app/agents_overview.rs", 12, "path", "#[path = \"agents_overview_loading.rs\"]", "mod loading;");
  ("src/app/agents_overview.rs", 15, "path", "#[path = \"agents_overview_selection.rs\"]", "mod selection;");
  ("src/app/agents_overview.rs", 72, "derive", "#[derive(Default)]", "pub(super) struct OverviewThreads {");
  ("src/app/agents_overview.rs", 116, "derive", "#[derive(Default)]", "pub(super) enum BlankRelease {");
  ("src/app/agents_overview.rs", 118, "default", "#[default]", "Queued,");
  ("src/app/agents_overview.rs", 256, "derive", "#[derive(Default)]", "pub(super) struct AgentsOverviewState {");
  ("src/app/agents_overview_details.rs", 38, "derive", "#[derive(Clone, Default)]", "pub(super) struct AgentsOverviewDetails {");
  ("src/app/agents_overview_details.rs", 54, "derive", "#[derive(Default)]", "pub(super) struct AgentsOverviewActivity {");
  ("src/app/agents_overview_discovery.rs", 142, "derive", "#[derive(Clone, Debug)]", "struct FirstPage {");
  ("src/app/agents_overview_discovery.rs", 149, "derive", "#[derive(Clone, Debug)]", "struct SourcePage {");
  ("src/app/agents_overview_discovery.rs", 174, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct AgentsOverviewDiscovery {");
  ("src/app/agents_overview_discovery.rs", 432, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(super) enum HistorySort {");
  ("src/app/agents_overview_discovery.rs", 434, "default", "#[default]", "Relevance,");
  ("src/app/agents_overview_discovery.rs", 440, "derive", "#[derive(Clone, Copy, Eq, Ord, PartialEq, PartialOrd)]", "pub(super) enum TitleMatch {");
  ("src/app/agents_overview_discovery.rs", 496, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct HistoryCursor {");
  ("src/app/agents_overview_discovery.rs", 553, "derive", "#[derive(Default)]", "pub(super) struct HistorySearch {");
  ("src/app/agents_overview_grouping.rs", 35, "derive", "#[derive(Default)]", "pub(super) struct WorkspaceGroups {");
  ("src/app/agents_overview_grouping.rs", 109, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, Ord, PartialEq, PartialOrd)]", "pub(in crate::app) enum AgentsOverviewGrouping {");
  ("src/app/agents_overview_grouping.rs", 111, "default", "#[default]", "Project,");
  ("src/app/agents_overview_new.rs", 12, "derive", "#[derive(Debug)]", "pub(crate) struct PendingWorktree {");
  ("src/app/agents_overview_pins.rs", 24, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct OverviewPins {");
  ("src/app/agents_overview_pins.rs", 32, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(super) enum SharedPins {");
  ("src/app/agents_overview_pins.rs", 34, "default", "#[default]", "Unknown,");
  ("src/app/agents_overview_pins.rs", 40, "derive", "#[derive(Clone, Debug)]", "struct DevicePins {");
  ("src/app/agents_overview_pins.rs", 48, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum PinTarget {");
  ("src/app/agents_overview_pins.rs", 55, "derive", "#[derive(Debug)]", "pub(crate) enum PinError {");
  ("src/app/agents_overview_preload.rs", 14, "derive", "#[derive(Eq, PartialEq)]", "pub(super) struct PreviewKey {");
  ("src/app/agents_overview_usage.rs", 29, "derive", "#[derive(Default)]", "pub(super) struct AgentsOverviewUsage {");
  ("src/app/agents_overview_view.rs", 5, "path", "#[path = \"agent_center/mod.rs\"]", "pub(super) mod command_center;");
  ("src/app/agents_overview_view.rs", 8, "path", "#[path = \"agents_overview_grouping.rs\"]", "mod grouping;");
  ("src/app/agents_overview_view.rs", 76, "derive", "#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]", "pub(super) enum AgentsOverviewGroup {");
  ("src/app/agents_overview_view.rs", 115, "derive", "#[derive(Clone)]", "pub(super) struct AgentsOverviewRow {");
  ("src/app/agents_overview_view.rs", 139, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "struct AgentsOverviewProjectGroup {");
  ("src/app/agents_overview_view.rs", 172, "derive", "#[derive(Clone, Copy)]", "enum RowTarget {");
  ("src/app/agents_overview_view.rs", 179, "derive", "#[derive(Clone, Copy)]", "pub(super) struct OpeningTask {");
  ("src/app/agents_overview_view.rs", 185, "derive", "#[derive(Default)]", "pub(super) struct AgentsOverviewViewState {");
  ("src/app/agents_overview_view.rs", 307, "derive", "#[derive(Clone)]", "pub(super) struct StartingTask {");
  ("src/app/agents_overview_view.rs", 314, "derive", "#[derive(Clone)]", "pub(super) struct AgentsOverviewView {");
  ("src/app/app_server_event_targets.rs", 34, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(super) enum ServerNotificationThreadTarget {");
  ("src/app/app_server_events.rs", 16, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "use crate::app_event::WindowsSandboxEnableMode;");
  ("src/app/app_server_events.rs", 871, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if let ServerNotification::WindowsSandboxSetupCompleted(result) = notification {");
  ("src/app/app_server_requests.rs", 23, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(super) struct AppServerRequestResolution {");
  ("src/app/app_server_requests.rs", 29, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(super) struct UnsupportedAppServerRequest {");
  ("src/app/app_server_requests.rs", 35, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum ResolvedAppServerRequest {");
  ("src/app/app_server_requests.rs", 63, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct ResolvedThreadAppServerRequest {");
  ("src/app/app_server_requests.rs", 83, "derive", "#[derive(Debug, Default)]", "pub(super) struct PendingAppServerRequests {");
  ("src/app/app_server_requests.rs", 610, "derive", "#[derive(Debug)]", "struct PendingUserInputRequest {");
  ("src/app/app_server_requests.rs", 616, "derive", "#[derive(Debug)]", "pub(in crate::app) struct PendingServerRequest {");
  ("src/app/app_server_requests.rs", 630, "derive", "#[derive(Debug, Clone, PartialEq, Eq, Hash)]", "struct McpRequestKey {");
  ("src/app/backend_preferences.rs", 8, "derive", "#[derive(Clone)]", "pub(crate) struct BackendPreferenceContext {");
  ("src/app/backend_registry.rs", 27, "derive", "#[derive(Default)]", "pub(super) struct BackendRegistry {");
  ("src/app/backend_registry.rs", 40, "derive", "#[derive(Default)]", "struct CloudAccountSkills {");
  ("src/app/backend_sessions.rs", 98, "derive", "#[derive(Clone, Copy)]", "pub(super) struct SessionSlot(usize);");
  ("src/app/backend_threads.rs", 267, "derive", "#[derive(Default)]", "pub(super) struct BackendThreads {");
  ("src/app/cloud_open.rs", 25, "derive", "#[derive(Debug, thiserror::Error)]", "pub(super) struct Canceled;");
  ("src/app/cloud_open.rs", 26, "error", "#[error(\"Returned to Command Center\")]", "pub(super) struct Canceled;");
  ("src/app/cloud_open.rs", 29, "derive", "#[derive(Clone, Copy, PartialEq)]", "pub(super) enum Phase {");
  ("src/app/cloud_rows.rs", 31, "derive", "#[derive(Default)]", "pub(super) struct CloudRows {");
  ("src/app/cloud_rows.rs", 51, "derive", "#[derive(Default)]", "struct Row {");
  ("src/app/cloud_switch_wait.rs", 23, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum ClipboardHandoff {");
  ("src/app/cloud_switch_wait.rs", 29, "derive", "#[derive(Clone, Copy)]", "enum CloudSwitchProgress {");
  ("src/app/cloud_task_reads.rs", 37, "derive", "#[derive(Default, derive_more::Debug)]", "pub(super) struct CloudTaskReads {");
  ("src/app/cloud_task_reads.rs", 38, "debug", "#[debug(\"CloudTaskReads(..)\")]", "pub(super) struct CloudTaskReads {");
  ("src/app/cloud_task_reads.rs", 136, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(super) struct Receipts(PathBuf);");
  ("src/app/config_persistence.rs", 1401, "cfg", "#[cfg(target_os = \"windows\")]", "pub(super) async fn verify_windows_sandbox_mode_after_setup(");
  ("src/app/config_toggles.rs", 12, "derive", "#[derive(Clone, Debug, Eq, Hash, PartialEq)]", "pub(super) enum Setting {");
  ("src/app/config_toggles.rs", 30, "derive", "#[derive(Debug)]", "pub(crate) struct Saved {");
  ("src/app/conversation_workspace.rs", 35, "must_use", "#[must_use]", "enum WorkspaceAction {");
  ("src/app/conversation_workspace.rs", 115, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum Pane {");
  ("src/app/conversation_workspace.rs", 121, "derive", "#[derive(Default)]", "pub(super) struct Workspace {");
  ("src/app/dots/directory.rs", 6, "derive", "#[derive(Default)]", "pub(in crate::app) struct Directory {");
  ("src/app/dots/directory.rs", 15, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(in crate::app) enum Discovery {");
  ("src/app/dots/directory.rs", 17, "default", "#[default]", "Idle,");
  ("src/app/dots/history.rs", 12, "derive", "#[derive(Clone, Copy, PartialEq)]", "pub(super) enum Window {");
  ("src/app/dots/images.rs", 16, "derive", "#[derive(Default)]", "pub(super) struct Previews {");
  ("src/app/dots/links.rs", 14, "derive", "#[derive(Default)]", "pub(super) struct TaskLinks {");
  ("src/app/dots/links.rs", 22, "derive", "#[derive(Default)]", "pub(super) struct Automations {");
  ("src/app/dots/mod.rs", 39, "derive", "#[derive(Default)]", "pub(super) struct State {");
  ("src/app/dots/mod.rs", 77, "derive", "#[derive(PartialEq, Eq)]", "enum HistoryState {");
  ("src/app/dots/reply_history.rs", 17, "derive", "#[derive(Default)]", "pub(super) struct ReplyThreadHistory {");
  ("src/app/dots/reply_history.rs", 33, "derive", "#[derive(Default)]", "struct Read {");
  ("src/app/dots/sending.rs", 47, "derive", "#[derive(Clone)]", "pub(super) struct Retry {");
  ("src/app/dots/sync.rs", 30, "derive", "#[derive(Default)]", "pub(super) struct RoomSync {");
  ("src/app/event_dispatch/legacy.rs", 10, "rustfmt::skip", "#[rustfmt::skip]", "pub(super) async fn run_legacy_event(");
  ("src/app/event_dispatch/legacy.rs", 1536, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "self.refresh_windows_sandbox_for_thread(app_server, thread_id).await;");
  ("src/app/event_dispatch/legacy.rs", 1538, "cfg", "#[cfg(not(any(target_os = \"windows\", test)))]", "let _ = thread_id;");
  ("src/app/event_dispatch/legacy.rs", 1545, "cfg", "#[cfg(target_os = \"windows\")]", "self.begin_windows_sandbox_setup(");
  ("src/app/event_dispatch/legacy.rs", 1553, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let _ = (preset, profile_selection);");
  ("src/app/event_dispatch/legacy.rs", 1560, "cfg", "#[cfg(target_os = \"windows\")]", "self.begin_windows_sandbox_setup(");
  ("src/app/event_dispatch/legacy.rs", 1568, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let _ = (preset, profile_selection);");
  ("src/app/event_dispatch/legacy.rs", 1576, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/event_dispatch/legacy.rs", 1580, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/app/event_dispatch/legacy.rs", 1650, "cfg", "#[cfg(not(target_os = \"windows\"))]", "{");
  ("src/app/event_dispatch/legacy.rs", 2252, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.chat_widget.windows_sandbox_local_server");
  ("src/app/event_dispatch/legacy.rs", 2270, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if self.chat_widget.windows_sandbox_local_server");
  ("src/app/event_dispatch.rs", 32, "cfg", "#[cfg(target_os = \"windows\")]", "use codex_app_server_protocol::WindowsSandboxSetupMode;");
  ("src/app/event_dispatch.rs", 106, "rustfmt::skip", "#[rustfmt::skip]", "fn dispatch_event(");
  ("src/app/event_dispatch.rs", 292, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/event_dispatch.rs", 1578, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "let windows_sandbox_setup_pending =");
  ("src/app/event_dispatch.rs", 1581, "cfg", "#[cfg(not(any(target_os = \"windows\", test)))]", "let windows_sandbox_setup_pending = false;");
  ("src/app/event_dispatch.rs", 1740, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/exit_summary.rs", 11, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub struct ResumableThread {");
  ("src/app/exit_summary.rs", 18, "derive", "#[derive(Debug, Clone)]", "pub struct DisconnectInfo {");
  ("src/app/exit_summary.rs", 182, "expect", "#[expect( clippy::print_stdout, reason = \"The terminal is restored before the CLI prints the exit summary.\" )]", "pub fn print_exit_messages(self) {");
  ("src/app/exit_summary.rs", 188, "cfg", "#[cfg(windows)]", "let _shutdown_ctrl_c = self.shutdown_ctrl_c.clone();");
  ("src/app/history_pagination.rs", 19, "path", "#[path = \"history_completion.rs\"]", "mod completion;");
  ("src/app/history_pagination.rs", 21, "path", "#[path = \"history_page_view.rs\"]", "mod page_view;");
  ("src/app/history_pagination.rs", 289, "allow", "#[allow( clippy::too_many_arguments, reason = \"Projection needs the thread context and whether its split turn has a rendered end.\" )]", "fn project_older_history_cells(");
  ("src/app/history_ui.rs", 297, "cfg", "#[cfg(target_os = \"macos\")]", "fn open_desktop_thread_url(url: &str) -> Result<(), String> {");
  ("src/app/history_ui.rs", 311, "cfg", "#[cfg(target_os = \"windows\")]", "fn open_desktop_thread_url(url: &str) -> Result<(), String> {");
  ("src/app/history_ui.rs", 336, "cfg", "#[cfg(target_os = \"windows\")]", "fn windows_desktop_app_launch_script(url: &str) -> String {");
  ("src/app/history_ui.rs", 357, "cfg", "#[cfg(target_os = \"windows\")]", "fn powershell_single_quoted_string(value: &str) -> String {");
  ("src/app/history_ui.rs", 362, "cfg", "#[cfg(not(any(target_os = \"macos\", target_os = \"windows\")))]", "fn open_desktop_thread_url(_url: &str) -> Result<(), String> {");
  ("src/app/input.rs", 18, "must_use", "#[must_use]", "enum KeyAction {");
  ("src/app/loaded_threads.rs", 28, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct LoadedSubagentThread {");
  ("src/app/model_welcome.rs", 22, "derive", "#[derive(Default)]", "pub(super) struct Introductions {");
  ("src/app/model_welcome.rs", 29, "derive", "#[derive(Default)]", "pub(crate) struct ModelWelcome {");
  ("src/app/model_welcome.rs", 67, "derive", "#[derive(Clone, PartialEq)]", "pub(super) struct Offer {");
  ("src/app/native_history.rs", 20, "derive", "#[derive(Default)]", "pub(super) struct NativeHistory {");
  ("src/app/owned_transcript.rs", 12, "path", "#[path = \"dots/panel.rs\"]", "mod dot_panel;");
  ("src/app/owned_transcript.rs", 45, "derive", "#[derive(Default)]", "pub(super) struct ConversationFrame {");
  ("src/app/owned_transcript.rs", 114, "derive", "#[derive(Default)]", "pub(super) struct PaintedConversation {");
  ("src/app/pane_motion.rs", 11, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct PaneMotion {");
  ("src/app/pending_interactive_replay.rs", 9, "derive", "#[derive(Debug, Default)]", "pub(super) struct PendingInteractiveReplayState {");
  ("src/app/pending_interactive_replay.rs", 14, "derive", "#[derive(Debug, PartialEq, Eq)]", "enum PendingInteractiveRequest {");
  ("src/app/platform_actions.rs", 9, "cfg", "#[cfg(target_os = \"windows\")]", "use codex_app_server_protocol::WindowsSandboxSetupMode;");
  ("src/app/platform_actions.rs", 11, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "use codex_utils_approval_presets::ApprovalPreset;");
  ("src/app/platform_actions.rs", 14, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum WindowsSandboxHost {");
  ("src/app/platform_actions.rs", 22, "derive", "#[derive(Default)]", "pub(super) struct WindowsSandboxState {");
  ("src/app/platform_actions.rs", 25, "cfg_attr", "#[cfg_attr(not(any(target_os = \"windows\", test)), allow(dead_code))]", "pub(super) prompt_after_trust: bool,");
  ("src/app/platform_actions.rs", 27, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(super) pending_setup: Option<(");
  ("src/app/platform_actions.rs", 35, "cfg", "#[cfg(target_os = \"windows\")]", "pub(super) async fn windows_sandbox_ready(app_server: &mut AppServerSession) -> bool {");
  ("src/app/platform_actions.rs", 73, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/platform_actions.rs", 82, "cfg", "#[cfg(not(any(target_os = \"windows\", test)))]", "{");
  ("src/app/platform_actions.rs", 88, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(super) async fn refresh_windows_sandbox_for_thread(");
  ("src/app/platform_actions.rs", 98, "cfg", "#[cfg(target_os = \"windows\")]", "if self.windows_sandbox_setup_is_local()");
  ("src/app/platform_actions.rs", 129, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(super) async fn refresh_windows_sandbox_config(");
  ("src/app/platform_actions.rs", 159, "cfg", "#[cfg(target_os = \"windows\")]", "pub(super) async fn begin_windows_sandbox_setup(");
  ("src/app/platform_actions.rs", 213, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "pub(super) fn finish_windows_sandbox_setup_start(");
  ("src/app/provider/editor/form.rs", 19, "derive", "#[derive(Clone, Default)]", "pub(crate) struct Draft {");
  ("src/app/provider/fields.rs", 7, "derive", "#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]", "pub(super) enum Field {");
  ("src/app/provider/write.rs", 29, "derive", "#[derive(derive_more::Debug, Clone)]", "pub(crate) enum Write {");
  ("src/app/provider/write.rs", 35, "debug", "#[debug(\"Settings(..)\")]", "Settings(Box<(editor::Draft, ModelProviderConfigWriteParams)>),");
  ("src/app/provider/write.rs", 39, "derive", "#[derive(Debug)]", "pub(crate) struct Completion {");
  ("src/app/provider/write.rs", 47, "derive", "#[derive(Debug)]", "enum SaveNotice {");
  ("src/app/provider.rs", 41, "derive", "#[derive(Debug)]", "pub(crate) enum Event {");
  ("src/app/provider.rs", 71, "derive", "#[derive(Debug)]", "pub(crate) struct Catalog {");
  ("src/app/rate_limit_refresh.rs", 8, "derive", "#[derive(Default)]", "pub(super) struct RateLimitRefreshState {");
  ("src/app/rate_limit_refresh.rs", 22, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(super) enum RateLimitRefreshOutcome {");
  ("src/app/rate_limit_refresh.rs", 29, "derive", "#[derive(PartialEq, Eq)]", "pub(super) enum RateLimitReadStatus {");
  ("src/app/recap.rs", 48, "path", "#[path = \"recap_history.rs\"]", "mod history;");
  ("src/app/recap.rs", 52, "derive", "#[derive(Debug, Deserialize, PartialEq, Eq)]", "struct GeneratedRecap {");
  ("src/app/recap.rs", 53, "serde", "#[serde(deny_unknown_fields)]", "struct GeneratedRecap {");
  ("src/app/recap.rs", 56, "serde", "#[serde(deserialize_with = \"Option::deserialize\")]", "next_action: Option<String>,");
  ("src/app/recap.rs", 106, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) struct RecapRequest {");
  ("src/app/recap.rs", 441, "derive", "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]", "pub(super) struct RecapProgress {");
  ("src/app/recap.rs", 466, "derive", "#[derive(Debug, Default)]", "pub(super) struct RecapState {");
  ("src/app/recap_history.rs", 93, "derive", "#[derive(Default)]", "struct Exchange {");
  ("src/app/reconnect.rs", 13, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(super) enum ReconnectPresentation {");
  ("src/app/reconnect.rs", 15, "default", "#[default]", "Conversation,");
  ("src/app/reconnect.rs", 22, "derive", "#[derive(Default)]", "pub(super) struct ReconnectState {");
  ("src/app/reconnect.rs", 43, "expect", "#[expect( clippy::too_many_arguments, reason = \"retain logical ownership across connection replacement\" )]", "pub(super) async fn reconnect(");
  ("src/app/reconnect.rs", 381, "cfg", "#[cfg(target_os = \"windows\")]", "if self.windows_sandbox_setup_is_local()");
  ("src/app/reconnect.rs", 419, "cfg", "#[cfg(windows)]", "self.chat_widget");
  ("src/app/reconnect.rs", 622, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "let interrupted_windows_setup = self.windows_sandbox.pending_setup.take().is_some();");
  ("src/app/reconnect.rs", 624, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/reconnect.rs", 781, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "if interrupted_windows_setup {");
  ("src/app/remote_control.rs", 22, "derive", "#[derive(Debug, Clone, Copy)]", "pub(crate) enum Action {");
  ("src/app/remote_control.rs", 341, "derive", "#[derive(serde::Deserialize)]", "struct Status {");
  ("src/app/resize_reflow.rs", 40, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) struct TerminalWidth(u16);");
  ("src/app/resume_config.rs", 293, "expect", "#[expect( clippy::too_many_arguments, reason = \"The destination target is explicit alongside the existing trust interaction inputs.\" )]", "pub(super) async fn confirm_directory_trust_for_target(");
  ("src/app/resume_config.rs", 366, "cfg", "#[cfg(target_os = \"windows\")]", "if result.directory_trust_persisted && self.current_displayed_thread_id().is_none() {");
  ("src/app/resume_preparation.rs", 19, "derive", "#[derive(Clone)]", "pub(super) struct BackendSettings {");
  ("src/app/resume_preparation.rs", 29, "derive", "#[derive(Clone, Default)]", "pub(super) struct RuntimeOverrides {");
  ("src/app/resume_preparation.rs", 45, "derive", "#[derive(Clone, Copy)]", "pub(super) enum ResumeSource<'a> {");
  ("src/app/resume_preparation.rs", 114, "derive", "#[derive(Debug, thiserror::Error)]", "enum CloudHistoryCheck {");
  ("src/app/resume_preparation.rs", 116, "error", "#[error(\"Cloud history is still catching up to a live reply.\")]", "PendingReply,");
  ("src/app/resume_preparation.rs", 118, "error", "#[error(\"Cloud could not restore the reply stream in time. Your draft is still here.\")]", "LockTimedOut,");
  ("src/app/resume_preparation.rs", 120, "error", "#[error( \"Cloud conversation history is unavailable. Sending is paused and your draft is saved here.\" )]", "Unavailable,");
  ("src/app/resume_preparation.rs", 126, "derive", "#[derive(PartialEq)]", "enum ResumePhase {");
  ("src/app/session_lifecycle.rs", 33, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum ResumeOrigin {");
  ("src/app/session_lifecycle.rs", 39, "derive", "#[derive(Clone, Copy)]", "pub(super) enum ThreadAttachPresentation {");
  ("src/app/session_lifecycle.rs", 72, "derive", "#[derive(Default)]", "pub(super) struct LoadedSubagentBackfill {");
  ("src/app/side.rs", 24, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum SideParentStatus {");
  ("src/app/side.rs", 145, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum SideParentStatusChange {");
  ("src/app/side.rs", 177, "derive", "#[derive(Clone, Debug)]", "pub(super) struct SideThreadState {");
  ("src/app/side_pane.rs", 37, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum ResizeTarget {");
  ("src/app/side_pane.rs", 46, "derive", "#[derive(Clone, Copy)]", "pub(super) struct PaneResize {");
  ("src/app/side_pane.rs", 53, "derive", "#[derive(Clone, Copy)]", "pub(super) struct DividerDrag {");
  ("src/app/side_pane.rs", 126, "derive", "#[derive(PartialEq)]", "pub(super) struct SidePaneLayout {");
  ("src/app/sidebar.rs", 28, "derive", "#[derive(Clone, Copy, Default, PartialEq, Eq)]", "pub(super) enum SidebarContent {");
  ("src/app/sidebar.rs", 30, "default", "#[default]", "Chooser,");
  ("src/app/sidebar.rs", 48, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum PaneFocus {");
  ("src/app/sidebar.rs", 81, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum ChooserSelection {");
  ("src/app/sidebar.rs", 90, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) struct SidebarInputState {");
  ("src/app/sidebar.rs", 103, "derive", "#[derive(Default)]", "pub(super) struct SidebarPane {");
  ("src/app/sidebar.rs", 882, "derive", "#[derive(PartialEq)]", "pub(super) enum SidebarLayout {");
  ("src/app/sidebar_agent_status.rs", 14, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum State {");
  ("src/app/sidebar_document/desktop_request.rs", 19, "derive", "#[derive(Default)]", "pub(in crate::app) enum DesktopRequest {");
  ("src/app/sidebar_document/desktop_request.rs", 21, "default", "#[default]", "Idle,");
  ("src/app/sidebar_document/desktop_request.rs", 45, "cfg", "#[cfg(target_os = \"linux\")]", "let deadline = if matches!(action, Action::OpenDefault | Action::OpenBrowser) {");
  ("src/app/sidebar_document/desktop_request.rs", 84, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/app/sidebar_document/desktop_request.rs", 96, "cfg", "#[cfg(not(target_os = \"linux\"))]", "// A stalled desktop service must not block runtime shutdown.");
  ("src/app/sidebar_document/desktop_request.rs", 153, "cfg", "#[cfg(target_os = \"linux\")]", "Ok(Ok(())) => {");
  ("src/app/sidebar_document/diff.rs", 22, "derive", "#[derive(Debug)]", "struct DiffChunk(String);");
  ("src/app/sidebar_document/open_error.rs", 43, "cfg", "#[cfg(windows)]", "if let Some(reason) =");
  ("src/app/sidebar_document/path_actions.rs", 33, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(in crate::app) enum FileAction {");
  ("src/app/sidebar_document/path_actions.rs", 57, "derive", "#[derive(Default)]", "pub(in crate::app) struct PathActions {");
  ("src/app/sidebar_document/watch.rs", 12, "cfg", "#[cfg(windows)]", "use crate::app_server_session::fs::windows_preview::PreviewError;");
  ("src/app/sidebar_document/watch.rs", 14, "cfg", "#[cfg(windows)]", "use crate::app_server_session::fs::windows_preview::WindowsPreview;");
  ("src/app/sidebar_document/watch.rs", 212, "cfg", "#[cfg(windows)]", "let preview = WindowsPreview::new(changes.clone());");
  ("src/app/sidebar_document/watch.rs", 221, "cfg", "#[cfg(windows)]", "if windows_files {");
  ("src/app/sidebar_document/watch.rs", 246, "cfg", "#[cfg(windows)]", "let local_file = local_file.filter(|_| reader.can_use_local_desktop());");
  ("src/app/sidebar_document/watch.rs", 276, "cfg", "#[cfg(windows)]", "if windows_files {");
  ("src/app/sidebar_document/watch.rs", 416, "cfg", "#[cfg(windows)]", "pub(super) async fn poll_windows_file<F>(");
  ("src/app/sidebar_document.rs", 91, "derive", "#[derive(Debug)]", "struct FileCell {");
  ("src/app/sidebar_document.rs", 1078, "allow", "#[allow( clippy::too_many_arguments, reason = \"The safe read needs both paths, and the caller supplies navigation and focus.\" )]", "pub(super) async fn open_resolved_document(");
  ("src/app/sidebar_input.rs", 12, "path", "#[path = \"sidebar_input_chooser.rs\"]", "mod chooser;");
  ("src/app/sidebar_input.rs", 15, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum SidebarTarget {");
  ("src/app/sidebar_input.rs", 24, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) struct SidebarPress {");
  ("src/app/sidebar_input_chooser.rs", 9, "derive", "#[derive(Clone, Copy)]", "struct ChooserContext {");
  ("src/app/sidebar_subagents.rs", 15, "path", "#[path = \"sidebar_agent_status.rs\"]", "mod status;");
  ("src/app/sidebar_subagents.rs", 30, "derive", "#[derive(Default)]", "pub(super) struct Overview {");
  ("src/app/startup.rs", 404, "cfg", "#[cfg(windows)]", "self.apply_startup_palette();");
  ("src/app/startup.rs", 408, "cfg", "#[cfg(any(windows, test))]", "pub(super) fn apply_startup_palette(&mut self) {");
  ("src/app/startup.rs", 427, "allow", "#[allow(clippy::too_many_arguments)]", "pub async fn run(");
  ("src/app/startup.rs", 524, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/app/startup.rs", 1364, "cfg", "#[cfg(not(debug_assertions))]", "let upgrade_version = crate::updates::get_upgrade_version(");
  ("src/app/startup.rs", 1678, "cfg", "#[cfg(not(debug_assertions))]", "let pre_loop_exit_reason = if let Some(latest_version) = upgrade_version {");
  ("src/app/startup.rs", 1696, "cfg", "#[cfg(debug_assertions)]", "let pre_loop_exit_reason: Option<ExitReason> = None;");
  ("src/app/startup.rs", 2574, "cfg", "#[cfg(windows)]", "if info.update_action.is_none() {");
  ("src/app/startup_prompts.rs", 13, "derive", "#[derive(Debug, PartialEq, Eq, Hash)]", "struct SkillLoadWarningKey {");
  ("src/app/startup_prompts.rs", 19, "derive", "#[derive(Debug, Default)]", "pub(super) struct SkillLoadWarningState {");
  ("src/app/startup_prompts.rs", 249, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(super) struct StartupTooltipOverride {");
  ("src/app/statusline_picker.rs", 32, "derive", "#[derive(Default)]", "struct DiscoveryFailures {");
  ("src/app/task_agents.rs", 10, "derive", "#[derive(Default)]", "pub(super) struct TaskAgents {");
  ("src/app/terminal_resume.rs", 27, "derive", "#[derive(Clone, derive_more::Debug)]", "pub(crate) struct Launch {");
  ("src/app/terminal_resume.rs", 28, "debug", "#[debug(\"Launch([redacted])\")]", "pub(crate) struct Launch {");
  ("src/app/terminal_resume.rs", 74, "derive", "#[derive(Clone, PartialEq)]", "struct WriteAccess {");
  ("src/app/thread_attachment.rs", 14, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) struct Target {");
  ("src/app/thread_attachment.rs", 27, "derive", "#[derive(Debug)]", "pub(crate) enum PreparedAttachment {");
  ("src/app/thread_attachment.rs", 37, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum SelectionMode {");
  ("src/app/thread_attachment.rs", 49, "derive", "#[derive(Debug)]", "pub(crate) struct Prepared {");
  ("src/app/thread_attachment.rs", 57, "derive", "#[derive(Default, PartialEq, Eq)]", "pub(super) enum CloseState {");
  ("src/app/thread_attachment.rs", 59, "default", "#[default]", "Open,");
  ("src/app/thread_attachment.rs", 68, "derive", "#[derive(Default)]", "pub(super) struct SubscriptionUpdates {");
  ("src/app/thread_events.rs", 18, "derive", "#[derive(Debug, Clone)]", "pub(super) struct ThreadEventSnapshot {");
  ("src/app/thread_events.rs", 28, "derive", "#[derive(Debug, Clone)]", "pub(super) enum ThreadBufferedEvent {");
  ("src/app/thread_events.rs", 52, "derive", "#[derive(Debug)]", "pub(crate) struct ThreadInterruptFailure {");
  ("src/app/thread_events.rs", 125, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(super) struct FeedbackThreadEvent {");
  ("src/app/thread_events.rs", 133, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) enum ThreadEventAttachment {");
  ("src/app/thread_events.rs", 140, "derive", "#[derive(Debug)]", "pub(super) struct ThreadEventStore {");
  ("src/app/thread_events.rs", 236, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "pub(super) fn new_with_session(");
  ("src/app/thread_events.rs", 984, "derive", "#[derive(Debug)]", "pub(super) struct ThreadEventChannel {");
  ("src/app/thread_events.rs", 1061, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "pub(super) fn new_with_session(");
  ("src/app/thread_open.rs", 9, "derive", "#[derive(Debug, thiserror::Error)]", "pub(super) struct HistoryReadError(color_eyre::Report);");
  ("src/app/thread_open.rs", 10, "error", "#[error(\"Failed to load chat history: {0}\")]", "pub(super) struct HistoryReadError(color_eyre::Report);");
  ("src/app/thread_open.rs", 18, "derive", "#[derive(Default)]", "pub(super) struct ThreadOpenState {");
  ("src/app/thread_rename.rs", 15, "derive", "#[derive(Clone, Copy)]", "pub(super) enum RenameOrigin {");
  ("src/app/thread_routing.rs", 2333, "allow", "#[allow(clippy::too_many_arguments)]", "pub(super) fn handle_skills_list_response(&mut self, response: SkillsListResponse) {");
  ("src/app/thread_title.rs", 45, "derive", "#[derive(Deserialize)]", "struct GeneratedThreadTitle {");
  ("src/app/thread_title.rs", 46, "serde", "#[serde(deny_unknown_fields)]", "struct GeneratedThreadTitle {");
  ("src/app/thread_title.rs", 230, "allow", "#[allow(clippy::too_many_arguments)]", "pub(super) fn on_thread_title_started(");
  ("src/app/thread_title.rs", 519, "derive", "#[derive(Default)]", "struct Exchange<'a> {");
  ("src/app/thread_view_lifecycle.rs", 462, "cfg", "#[cfg(any(target_os = \"windows\", test))]", "{");
  ("src/app/thread_views.rs", 195, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "enum ViewAddress {");
  ("src/app/transcript_export.rs", 349, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct ExportConflict {");
  ("src/app/transcript_export.rs", 390, "cfg", "#[cfg(windows)]", "if !matches!(parent.components().next(), Some(std::path::Component::Prefix(prefix))");
  ("src/app/transcript_export.rs", 410, "cfg", "#[cfg(unix)]", "{");
  ("src/app/transcript_export.rs", 433, "derive", "#[derive(Debug, PartialEq)]", "enum SaveOutcome {");
  ("src/app/turn_tips.rs", 16, "derive", "#[derive(Default)]", "pub(super) struct TurnTips {");
  ("src/app/turn_tips.rs", 43, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum TipSurface {");
  ("src/app/user_verification.rs", 101, "allow", "#[allow(clippy::too_many_arguments)]", "pub(super) async fn finish_user_verification(");
  ("src/app/user_verification_requests.rs", 12, "derive", "#[derive(Debug, Default)]", "pub(super) struct UserVerificationRequests {");
  ("src/app/user_verification_requests.rs", 17, "derive", "#[derive(Debug)]", "struct PendingVerification {");
  ("src/app/view_history.rs", 9, "derive", "#[derive(Default)]", "pub(super) struct HistoryOutput<'a> {");
  ("src/app/view_history.rs", 37, "derive", "#[derive(Default)]", "pub(super) struct StreamOutcome {");
  ("src/app.rs", 22, "cfg", "#[cfg(target_os = \"windows\")]", "use crate::app_event::WindowsSandboxEnableMode;");
  ("src/app.rs", 56, "cfg", "#[cfg(not(debug_assertions))]", "use crate::history_cell::UpdateAvailableHistoryCell;");
  ("src/app.rs", 199, "cfg", "#[cfg(any(unix, windows))]", "mod agents_overview;");
  ("src/app.rs", 492, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "struct AutoReviewMode {");
  ("src/app.rs", 527, "derive", "#[derive(Debug, Clone, Default)]", "pub struct AppExitInfo {");
  ("src/app.rs", 530, "cfg", "#[cfg(windows)]", "pub shutdown_ctrl_c: Option<Arc<tokio::signal::windows::CtrlC>>,");
  ("src/app.rs", 553, "derive", "#[derive(Clone, Copy)]", "enum ThreadTransition {");
  ("src/app.rs", 559, "derive", "#[derive(Debug)]", "pub(crate) enum AppRunControl {");
  ("src/app.rs", 565, "derive", "#[derive(Debug, Clone, Default)]", "pub enum ExitReason {");
  ("src/app.rs", 567, "default", "#[default]", "UserRequested,");
  ("src/app.rs", 594, "derive", "#[derive(Debug, Default)]", "struct InitialHistoryReplayBuffer {");
  ("src/app.rs", 739, "derive", "#[derive(Debug, Clone, PartialEq)]", "struct RuntimePermissionProfileOverride {");
  ("src/app.rs", 748, "derive", "#[derive(Debug, Clone, Copy, PartialEq)]", "enum RuntimeApprovalPolicyOverride {");
  ("src/app.rs", 762, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum RuntimePolicyOverrideScope {");
  ("src/app.rs", 768, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "enum RuntimePermissionProfileTurnOverride {");
  ("src/app.rs", 889, "cfg", "#[cfg(unix)]", "if let Some(message) = tui.event_broker.take_suspend_timeout_message() {");
  ("src/app_backtrack.rs", 62, "derive", "#[derive(Default)]", "pub(crate) struct BacktrackState {");
  ("src/app_backtrack.rs", 117, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct BacktrackSelection {");
  ("src/app_command.rs", 28, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(crate) struct RealtimeSdp(String);");
  ("src/app_command.rs", 51, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(crate) struct RealtimeSpeechText(String);");
  ("src/app_command.rs", 78, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum CloudSubmissionIntent {");
  ("src/app_command.rs", 90, "allow", "#[allow(clippy::large_enum_variant)]", "pub(crate) enum AppCommand {");
  ("src/app_command.rs", 91, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) enum AppCommand {");
  ("src/app_command.rs", 195, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum UserVerificationResponse {");
  ("src/app_command.rs", 203, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct UserVerificationFailure {");
  ("src/app_command.rs", 231, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn user_turn(");
  ("src/app_command.rs", 267, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn override_turn_context(");
  ("src/app_event.rs", 74, "derive", "#[derive(Debug)]", "pub(crate) struct RealtimeWebrtcStartupFailure {");
  ("src/app_event.rs", 81, "derive", "#[derive(Clone, Copy, Debug)]", "pub(crate) enum VoiceControl {");
  ("src/app_event.rs", 89, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum AgentsOverviewAction {");
  ("src/app_event.rs", 96, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ManagedWorktreeMode {");
  ("src/app_event.rs", 104, "derive", "#[derive(Debug)]", "pub(crate) struct ManagedWorktreeTransition {");
  ("src/app_event.rs", 115, "derive", "#[derive(Debug)]", "pub(crate) struct ManagedWorktreeCreated {");
  ("src/app_event.rs", 130, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ThreadGoalSetMode {");
  ("src/app_event.rs", 144, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct HistoryBatchEntryResponse {");
  ]

(* ---- attribute effect semantics ---- *)

type effect =
  | Cfg_gate of string
  | Cfg_attr_gate of string * string
  | Derive_traits of string list
  | Serde_directives of string list
  | Path_redirect of string
  | Default_variant
  | Error_format of string
  | Debug_format of string
  | Must_use of string option
  | Allow_lint of string
  | Expect_lint of string
  | Rustfmt_skip
  | Strum_directives of string list
  | Clap_directives of string list
  | Arg_directives of string list
  | Command_directives of string list
  | Inline_hint of string option
  | From_conversion
  | Repr_directives of string list
  | Deny_lint of string
  | Recursion_limit of string
  | Link_directives of string list
  | Track_caller
  | Test_harness of string * string option
  | Serial_test of string option
  | Ignore_test of string option
  | Should_panic of string option
  | Other_attribute of string

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let trim = Codex_markdown_table_render.trim_whitespace

(* Attribute head and parenthesised argument text, if any:
   #[head(args)] / #[head = "value"] / #[head]. *)
let head_and_args attr =
  let s = trim attr in
  let s =
    if starts_with "#![" s then String.sub s 3 (String.length s - 3)
    else if starts_with "#[" s then String.sub s 2 (String.length s - 2)
    else s
  in
  let s =
    if String.length s > 0 && s.[String.length s - 1] = ']'
    then String.sub s 0 (String.length s - 1) else s
  in
  let n = String.length s in
  let i = ref 0 in
  while !i < n
        && (let c = s.[!i] in
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9') || c = '_' || c = ':')
  do incr i done;
  let head = String.sub s 0 !i in
  let rest = trim (String.sub s !i (n - !i)) in
  let args =
    if String.length rest >= 2 && rest.[0] = '('
       && rest.[String.length rest - 1] = ')'
    then Some (String.sub rest 1 (String.length rest - 2))
    else if starts_with "= " rest
    then Some (trim (String.sub rest 2 (String.length rest - 2)))
    else if rest = "" then None
    else Some rest
  in
  (head, args)

(* Split on top-level commas: nested (), [], {} and string
   literals do not split (serde/clap directive lists). *)
let split_top_level text =
  let parts = ref [] and buf = Buffer.create 32 in
  let depth = ref 0 and in_str = ref false and esc = ref false in
  String.iter
    (fun c ->
      if !in_str then begin
        Buffer.add_char buf c;
        if !esc then esc := false
        else if c = '\\' then esc := true
        else if c = '"' then in_str := false
      end else
        match c with
        | '"' -> in_str := true; Buffer.add_char buf c
        | '(' | '[' | '{' -> incr depth; Buffer.add_char buf c
        | ')' | ']' | '}' -> decr depth; Buffer.add_char buf c
        | ',' when !depth = 0 ->
            parts := trim (Buffer.contents buf) :: !parts;
            Buffer.clear buf
        | c -> Buffer.add_char buf c)
    text;
  let last = trim (Buffer.contents buf) in
  let parts = if last = "" then !parts else last :: !parts in
  List.rev parts

let unquote s =
  let s = trim s in
  if String.length s >= 2 && s.[0] = '"'
     && s.[String.length s - 1] = '"'
  then String.sub s 1 (String.length s - 2)
  else s

let classify attr =
  match head_and_args attr with
  | "cfg", Some expr -> Cfg_gate (trim expr)
  | "cfg_attr", Some args -> (
      match split_top_level args with
      | cond :: rest -> Cfg_attr_gate (cond, String.concat ", " rest)
      | [] -> Other_attribute attr)
  | "derive", Some args -> Derive_traits (split_top_level args)
  | "serde", Some args -> Serde_directives (split_top_level args)
  | "path", Some value -> Path_redirect (unquote value)
  | "default", None -> Default_variant
  | "error", Some fmt -> Error_format (unquote (trim fmt))
  | "debug", Some fmt -> Debug_format (unquote (trim fmt))
  | "must_use", args -> Must_use (Option.map unquote args)
  | "allow", Some lint -> Allow_lint (trim lint)
  | "expect", Some lint -> Expect_lint (trim lint)
  | "rustfmt::skip", None -> Rustfmt_skip
  | "strum", Some args -> Strum_directives (split_top_level args)
  | "clap", Some args -> Clap_directives (split_top_level args)
  | "arg", Some args -> Arg_directives (split_top_level args)
  | "command", Some args -> Command_directives (split_top_level args)
  | "inline", args -> Inline_hint args
  | "from", None -> From_conversion
  | "repr", Some args -> Repr_directives (split_top_level args)
  | "deny", Some lint -> Deny_lint (trim lint)
  | "recursion_limit", Some value ->
      Recursion_limit (unquote value)
  | "link", Some args -> Link_directives (split_top_level args)
  | "track_caller", None -> Track_caller
  | "test", args -> Test_harness ("test", args)
  | "tokio::test", args -> Test_harness ("tokio::test", args)
  | ("serial" | "serial_test::serial"), args -> Serial_test args
  | "ignore", args -> Ignore_test args
  | "should_panic", args -> Should_panic args
  | head, _ -> Other_attribute head

(* cfg expression evaluation: all/any/not over bare flags
   (unix, windows, test, debug_assertions) and key = "value"
   facts (target_os = "linux").  Facts are given as
   "flag" or "key=value" strings; an unknown flag or key is
   false, exactly as a cfg name the target does not set. *)
type cfg_token =
  | T_ident of string
  | T_string of string
  | T_lparen | T_rparen | T_comma | T_eq

let cfg_tokens expr =
  let n = String.length expr in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      match expr.[i] with
      | ' ' | '\t' | '\n' | '\r' -> go (i + 1) acc
      | '(' -> go (i + 1) (T_lparen :: acc)
      | ')' -> go (i + 1) (T_rparen :: acc)
      | ',' -> go (i + 1) (T_comma :: acc)
      | '=' -> go (i + 1) (T_eq :: acc)
      | '"' ->
          let j = ref (i + 1) in
          while !j < n && expr.[!j] <> '"' do incr j done;
          go (!j + 1)
            (T_string (String.sub expr (i + 1) (!j - i - 1)) :: acc)
      | _c ->
          let j = ref i in
          while !j < n
                && (let d = expr.[!j] in
                    (d >= 'a' && d <= 'z') || (d >= 'A' && d <= 'Z')
                    || (d >= '0' && d <= '9') || d = '_')
          do incr j done;
          if !j = i then go (i + 1) acc
          else go !j (T_ident (String.sub expr i (!j - i)) :: acc)
  in
  go 0 []

let eval_cfg expr facts =
  let toks = Array.of_list (cfg_tokens expr) in
  let pos = ref 0 in
  let peek () =
    if !pos < Array.length toks then Some toks.(!pos) else None
  in
  let bump () = incr pos in
  let rec parse () =
    match peek () with
    | Some (T_ident ("all" | "any" | "not" as op)) ->
        bump ();
        (match peek () with Some T_lparen -> bump () | _ -> ());
        let values = parse_list () in
        (match peek () with Some T_rparen -> bump () | _ -> ());
        (match op with
         | "all" -> List.for_all (fun v -> v) values
         | "any" -> List.exists (fun v -> v) values
         | _ -> (match values with [ v ] -> not v | _ -> false))
    | Some (T_ident key) ->
        bump ();
        (match peek () with
         | Some T_eq ->
             bump ();
             (match peek () with
              | Some (T_string value) ->
                  bump ();
                  List.mem (key ^ "=" ^ value) facts
              | _ -> false)
         | _ -> List.mem key facts)
    | _ -> bump (); false
  and parse_list () =
    match peek () with
    | Some T_rparen | None -> []
    | _ ->
        let v = parse () in
        (match peek () with
         | Some T_comma -> bump (); v :: parse_list ()
         | _ -> [ v ])
  in
  parse ()

(* #[default] variant name from the target line: the
   embodied chunk's ten defaults, in source order.  These
   pin the Default::default() variant upstream selects;
   occx previously had no explicit default constructor for
   several of these enums. *)
let default_variant_name target =
  let t = trim target in
  let t =
    if String.length t > 0 && t.[String.length t - 1] = ','
    then String.sub t 0 (String.length t - 1) else t
  in
  trim t

let embodied_default_variants =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "default" then Some (default_variant_name target)
      else None)
    embodied_entries

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

let attribute_activation_app_pin =
  List.length embodied_entries = 350
  && count_head "derive" = 227 && count_head "cfg" = 69
  && count_head "path" = 14 && count_head "default" = 10
  && count_head "allow" = 9 && count_head "error" = 5
  && count_head "debug" = 3 && count_head "expect" = 3
  && count_head "cfg_attr" = 3 && count_head "serde" = 3
  && count_head "must_use" = 2
  && count_head "rustfmt::skip" = 2
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match classify attr with
         | Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && classify "#[derive(Clone, Copy)]"
     = Derive_traits [ "Clone"; "Copy" ]
  && classify "#[serde(deny_unknown_fields)]"
     = Serde_directives [ "deny_unknown_fields" ]
  && classify "#[path = \"agents_overview_new.rs\"]"
     = Path_redirect "agents_overview_new.rs"
  && classify "#[error(\"Returned to Command Center\")]"
     = Error_format "Returned to Command Center"
  && classify "#[must_use]" = Must_use None
  && classify "#[default]" = Default_variant
  && eval_cfg "any(target_os = \"windows\", test)"
       [ "target_os=linux" ] = false
  && eval_cfg "any(target_os = \"windows\", test)"
       [ "target_os=linux"; "test" ]
  && eval_cfg "not(any(target_os = \"macos\", target_os = \"windows\"))"
       [ "target_os=linux" ]
  && eval_cfg "all(test, unix)" [ "test"; "unix" ]
  && eval_cfg "all(test, unix)" [ "unix" ] = false
  && eval_cfg "not(debug_assertions)" [ "target_os=linux" ]
  && eval_cfg "cfg_attr_never" [] = false
  && embodied_default_variants
     = [ "Queued"; "Relevance"; "Project"; "Unknown"; "Idle";
         "Conversation"; "Chooser"; "Idle"; "Open";
         "UserRequested" ]
