(* Attribute semantics surface: third embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-one).  Upstream codex-rs/tui at 52baeae:
   the next 350 production-semantic attribute occurrences
   in path order after round forty's cli.rs no_daemon arg
   (cli.rs config_overrides clap skip ..
   history_cell/patches.rs PendingGeneratedImages derive),
   where production-semantic means a non-test file, a
   non-test-harness head, and not a pure test gate
   (cfg(test) / cfg(all(test, ..)) / cfg_attr(test, ..) /
   path to a test file, inner #![cfg(test)] included).
   Each entry carries source, line, head, full attribute
   text (whitespace-collapsed) and target line, moved
   verbatim out of the codex_attribute_residual_*
   registry.  The effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect; this
   chunk is the first to embody #[serial] (the two
   external-editor tests that must not run concurrently
   because they mutate VISUAL/EDITOR), on top of cfg
   gating, derive trait sets, serde directives, path
   redirects, default variants, error formats, clap skip
   and lint allow/expect.  ococ overlap: registry only,
   no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface
module B = Codex_attribute_app_event_to_cli_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/cli.rs", 104, "clap", "#[clap(skip)]", "pub config_overrides: CliConfigOverrides,");
  ("src/cli.rs", 122, "derive", "#[derive(Clone, Debug, Default)]", "pub struct TuiSharedCliOptions(SharedCliOptions);");
  ("src/clipboard_copy/primary.rs", 3, "cfg", "#[cfg(target_os = \"linux\")]", "use super::ClipboardLease;");
  ("src/clipboard_copy/primary.rs", 8, "cfg", "#[cfg(target_os = \"linux\")]", "pub(super) fn copy(");
  ("src/clipboard_copy/primary.rs", 24, "cfg", "#[cfg(not(target_os = \"linux\"))]", "pub(super) fn copy(");
  ("src/clipboard_copy/primary.rs", 32, "cfg", "#[cfg(target_os = \"linux\")]", "pub(super) fn read(deadline: Instant) -> Result<String, String> {");
  ("src/clipboard_copy/primary.rs", 46, "cfg", "#[cfg(not(target_os = \"linux\"))]", "pub(super) fn read(_deadline: Instant) -> Result<String, String> {");
  ("src/clipboard_copy/worker.rs", 86, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(crate) enum CopyDestination {");
  ("src/clipboard_copy/worker.rs", 103, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum PasteSource {");
  ("src/clipboard_copy/worker.rs", 138, "derive", "#[derive(Default)]", "enum Backend {");
  ("src/clipboard_copy/worker.rs", 140, "default", "#[default]", "NotStarted,");
  ("src/clipboard_copy/worker.rs", 163, "derive", "#[derive(Default)]", "pub(crate) struct ClipboardWorker {");
  ("src/clipboard_copy/worker.rs", 470, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "drop((lease, primary_lease));");
  ("src/clipboard_copy/wsl.rs", 6, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "use std::path::PathBuf;");
  ("src/clipboard_copy/wsl.rs", 8, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "use std::sync::Mutex;");
  ("src/clipboard_copy/wsl.rs", 10, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "use std::sync::mpsc;");
  ("src/clipboard_copy/wsl.rs", 12, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "use std::time::Instant;");
  ("src/clipboard_copy/wsl.rs", 15, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "type Pending<T> = Mutex<Option<mpsc::Receiver<Result<T, String>>>>;");
  ("src/clipboard_copy/wsl.rs", 18, "cfg", "#[cfg(target_os = \"linux\")]", "pub(super) fn copy(text: &str, deadline: Instant) -> Result<(), String> {");
  ("src/clipboard_copy/wsl.rs", 54, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "async fn copy_with_writers(");
  ("src/clipboard_copy/wsl.rs", 97, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "async fn write_writer(");
  ("src/clipboard_copy/wsl.rs", 114, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "fn clip_input(text: &str) -> Option<std::borrow::Cow<'_, str>> {");
  ("src/clipboard_copy/wsl.rs", 129, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "fn command(executable: &std::path::Path, path: &std::ffi::OsStr) -> tokio::process::Command {");
  ("src/clipboard_copy/wsl.rs", 141, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "fn shell_command(executable: &std::path::Path, path: &std::ffi::OsStr) -> tokio::process::Command {");
  ("src/clipboard_copy/wsl.rs", 148, "cfg", "#[cfg(not(target_os = \"linux\"))]", "pub(super) fn copy(_text: &str, _deadline: std::time::Instant) -> Result<(), String> {");
  ("src/clipboard_copy/wsl.rs", 153, "cfg", "#[cfg(target_os = \"linux\")]", "pub(super) fn native_clipboard() -> Result<arboard::Clipboard, String> {");
  ("src/clipboard_copy/wsl.rs", 165, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "fn read_only_setup<T: Send + 'static>(");
  ("src/clipboard_copy/wsl.rs", 195, "cfg", "#[cfg(not(any(target_os = \"linux\", target_os = \"android\")))]", "pub(super) fn native_clipboard() -> Result<arboard::Clipboard, String> {");
  ("src/clipboard_copy/wsl.rs", 200, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "async fn write_command(");
  ("src/clipboard_copy.rs", 41, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum CopyFormat {");
  ("src/clipboard_copy.rs", 70, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum CopyStatus {");
  ("src/clipboard_copy.rs", 112, "cfg", "#[cfg(not(target_os = \"android\"))]", "let native_copy = {");
  ("src/clipboard_copy.rs", 125, "cfg", "#[cfg(target_os = \"android\")]", "let native_copy = |_text: &str, _html: Option<&str>| {");
  ("src/clipboard_copy.rs", 148, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "_clipboard: Option<arboard::Clipboard>,");
  ("src/clipboard_copy.rs", 153, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "fn native(clipboard: arboard::Clipboard) -> Self {");
  ("src/clipboard_copy.rs", 163, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "_clipboard: None,");
  ("src/clipboard_copy.rs", 170, "derive", "#[derive(Clone, Copy)]", "struct CopyEnvironment {");
  ("src/clipboard_copy.rs", 278, "cfg", "#[cfg(not(target_os = \"android\"))]", "fn arboard_copy(");
  ("src/clipboard_copy.rs", 291, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "{");
  ("src/clipboard_copy.rs", 295, "cfg", "#[cfg(not(any(target_os = \"linux\", target_os = \"openbsd\")))]", "{");
  ("src/clipboard_copy.rs", 303, "cfg", "#[cfg(unix)]", "{");
  ("src/clipboard_paste/image_job.rs", 6, "cfg", "#[cfg(target_os = \"linux\")]", "use super::PastedImages;");
  ("src/clipboard_paste/image_job.rs", 40, "derive", "#[derive(Default)]", "pub(crate) struct ImageWorker {");
  ("src/clipboard_paste/image_job.rs", 80, "cfg", "#[cfg(target_os = \"linux\")]", "let result = result.or_else(|err| {");
  ("src/clipboard_paste/text.rs", 9, "cfg", "#[cfg(target_os = \"linux\")]", "let windows = (super::is_probably_wsl() && !crate::terminal_capabilities::is_ssh_session())");
  ("src/clipboard_paste/text.rs", 60, "cfg", "#[cfg(target_os = \"linux\")]", "if let Some(windows) = &windows {");
  ("src/clipboard_paste/text.rs", 72, "cfg", "#[cfg(not(target_os = \"android\"))]", "{");
  ("src/clipboard_paste/text.rs", 79, "cfg", "#[cfg(target_os = \"android\")]", "{");
  ("src/clipboard_paste/text.rs", 86, "cfg", "#[cfg(not(target_os = \"android\"))]", "pub(crate) fn native_result(");
  ("src/clipboard_paste/text.rs", 109, "cfg", "#[cfg(target_os = \"linux\")]", "fn start_windows_reader(");
  ("src/clipboard_paste/text.rs", 147, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "async fn read_command(");
  ("src/clipboard_paste.rs", 5, "cfg", "#[cfg(target_os = \"macos\")]", "mod macos;");
  ("src/clipboard_paste.rs", 8, "cfg", "#[cfg(windows)]", "mod windows;");
  ("src/clipboard_paste.rs", 10, "cfg", "#[cfg(target_os = \"linux\")]", "mod wsl_image;");
  ("src/clipboard_paste.rs", 22, "derive", "#[derive(Debug, Default)]", "pub(crate) struct PastedImages(Mutex<HashMap<PathBuf, (tempfile::TempPath, std::ffi::OsString)>>);");
  ("src/clipboard_paste.rs", 113, "derive", "#[derive(Debug, Clone)]", "pub enum PasteImageError {");
  ("src/clipboard_paste.rs", 121, "cfg", "#[cfg(target_os = \"linux\")]", "Cancelled,");
  ("src/clipboard_paste.rs", 140, "cfg", "#[cfg(target_os = \"linux\")]", "PasteImageError::Cancelled => write!(f, \"clipboard image paste cancelled\"),");
  ("src/clipboard_paste.rs", 153, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum EncodedImageFormat {");
  ("src/clipboard_paste.rs", 171, "cfg", "#[cfg(not(target_os = \"android\"))]", "pub(crate) fn read_clipboard_images(");
  ("src/clipboard_paste.rs", 217, "cfg", "#[cfg(not(target_os = \"android\"))]", "fn clipboard_images(");
  ("src/clipboard_paste.rs", 236, "cfg", "#[cfg(not(target_os = \"android\"))]", "fn read_clipboard_bitmap(");
  ("src/clipboard_paste.rs", 240, "cfg", "#[cfg(target_os = \"macos\")]", "if let Some(image) = macos::clipboard_image() {");
  ("src/clipboard_paste.rs", 245, "cfg", "#[cfg(windows)]", "if let Some(result) = windows::clipboard_image() {");
  ("src/clipboard_paste.rs", 278, "cfg", "#[cfg(target_os = \"android\")]", "pub(crate) fn read_clipboard_images(");
  ("src/clipboard_paste.rs", 289, "cfg", "#[cfg(any(target_os = \"linux\", all(test, windows)))]", "const WSL_IMAGE_SCRIPT: &str = include_str!(\"../assets/wsl_clipboard_image.ps1\");");
  ("src/clipboard_paste.rs", 293, "cfg", "#[cfg(target_os = \"linux\")]", "fn try_wsl_clipboard_fallback(");
  ("src/clipboard_paste.rs", 420, "cfg", "#[cfg(target_os = \"linux\")]", "if is_windows_drive_path(&path) && is_probably_wsl() {");
  ("src/clipboard_paste.rs", 428, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) fn is_probably_wsl() -> bool {");
  ("src/clipboard_paste.rs", 444, "cfg", "#[cfg(target_os = \"linux\")]", "fn convert_windows_path_to_wsl(input: &str) -> Option<PathBuf> {");
  ("src/clipboard_paste.rs", 451, "cfg", "#[cfg(target_os = \"linux\")]", "fn convert_windows_path(");
  ("src/clipboard_paste.rs", 493, "cfg", "#[cfg(target_os = \"linux\")]", "fn windows_path_on_default_mount(input: &str, mountinfo: &[u8]) -> Option<PathBuf> {");
  ("src/clipboard_paste.rs", 562, "cfg", "#[cfg(not(windows))]", "fn normalize_file_url() {");
  ("src/clipboard_paste.rs", 627, "cfg", "#[cfg(target_os = \"linux\")]", "let expected = if is_probably_wsl() {");
  ("src/clipboard_paste.rs", 656, "cfg", "#[cfg(target_os = \"linux\")]", "fn windows_path_fallback_requires_missing_wslpath_and_default_mount() {");
  ("src/clock_format.rs", 6, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ClockFormat {");
  ("src/clock_format.rs", 33, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"android\", test))]", "fn time_locale(");
  ("src/clock_format.rs", 42, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"android\"))]", "fn detect() -> Option<ClockFormat> {");
  ("src/clock_format.rs", 48, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"android\", test))]", "fn detect_time_locale(locale: &str) -> Option<ClockFormat> {");
  ("src/clock_format.rs", 53, "cfg", "#[cfg(all(target_os = \"linux\", target_env = \"gnu\"))]", "{");
  ("src/clock_format.rs", 75, "cfg", "#[cfg(not(all(target_os = \"linux\", target_env = \"gnu\")))]", "None");
  ("src/clock_format.rs", 79, "cfg", "#[cfg(any(all(target_os = \"linux\", target_env = \"gnu\"), test))]", "fn parse_strftime(pattern: &[u8]) -> Option<ClockFormat> {");
  ("src/clock_format.rs", 108, "cfg", "#[cfg(target_os = \"macos\")]", "fn detect() -> Option<ClockFormat> {");
  ("src/clock_format.rs", 123, "cfg", "#[cfg(windows)]", "fn detect() -> Option<ClockFormat> {");
  ("src/clock_format.rs", 156, "cfg", "#[cfg(any(target_os = \"macos\", windows, test))]", "fn parse_native_pattern(pattern: &str, hour_symbols: &str) -> Option<ClockFormat> {");
  ("src/clock_format.rs", 186, "cfg", "#[cfg(not(any( target_os = \"linux\", target_os = \"android\", target_os = \"macos\", windows )))]", "fn detect() -> Option<ClockFormat> {");
  ("src/command_output.rs", 10, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "pub(crate) fn wsl_command(executable: &std::path::Path) -> tokio::process::Command {");
  ("src/command_output.rs", 21, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "pub(crate) async fn stop_wsl_helper(child: &mut tokio::process::Child) -> std::io::Result<()> {");
  ("src/config_panel/mod.rs", 49, "derive", "#[derive(Default)]", "struct PickerState {");
  ("src/config_panel/mod.rs", 57, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ConfigEditor {");
  ("src/config_panel/mod.rs", 74, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum ResumeCurrentAvailability {");
  ("src/config_panel/mod.rs", 91, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct ConfigPanelStatus {");
  ("src/config_panel/mod.rs", 102, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ConfigEditorHandoff {");
  ("src/config_panel/mod.rs", 109, "derive", "#[derive(Debug)]", "struct ConfigEditorActivation {");
  ("src/config_panel/mod.rs", 216, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum ConfigSection {");
  ("src/config_panel/render.rs", 466, "derive", "#[derive(Clone, Copy)]", "enum SettingItemContext {");
  ("src/config_panel/toggle.rs", 13, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ConfigToggle {");
  ("src/config_panel/toggle.rs", 28, "derive", "#[derive(Clone, Copy, Debug, PartialEq)]", "pub(crate) enum ConfigPreference {");
  ("src/config_update.rs", 45, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ProjectTrustHost {");
  ("src/config_update.rs", 51, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct RemoteProjectTrust {");
  ("src/config_update.rs", 514, "derive", "#[derive(serde::Deserialize)]", "pub(crate) struct EffectiveConfig {");
  ("src/copy_input_guard.rs", 6, "derive", "#[derive(Debug)]", "pub(crate) struct CopyInputGuard(pub(crate) AppEventSender);");
  ("src/custom_terminal.rs", 26, "cfg", "#[cfg(target_os = \"macos\")]", "use std::os::fd::AsRawFd;");
  ("src/custom_terminal.rs", 116, "allow", "#[allow(clippy::needless_pass_by_value)]", "pub fn render_widget_ref<W: WidgetRef>(&mut self, widget: W, area: Rect) {");
  ("src/custom_terminal.rs", 146, "derive", "#[derive(Debug, Default, Clone, Eq, PartialEq, Hash)]", "pub struct Terminal<B>");
  ("src/custom_terminal.rs", 618, "allow", "#[allow(dead_code)]", "pub fn get_cursor_position(&mut self) -> io::Result<Position> {");
  ("src/custom_terminal.rs", 725, "cfg", "#[cfg(target_os = \"macos\")]", "if self.uses_stdout {");
  ("src/custom_terminal.rs", 734, "cfg", "#[cfg(target_os = \"macos\")]", "fn size_from_fd_or_backend(&self, output: &impl AsRawFd) -> io::Result<Size> {");
  ("src/custom_terminal.rs", 753, "derive", "#[derive(Debug, IsVariant)]", "enum DrawCommand {");
  ("src/custom_terminal.rs", 759, "allow", "#[allow(deprecated)]", "fn is_skip(cell: &Cell) -> bool {");
  ("src/custom_terminal.rs", 1077, "path", "#[path = \"custom_terminal/tests\"]", "mod tests {");
  ("src/custom_terminal.rs", 1480, "cfg", "#[cfg(target_os = \"macos\")]", "fn terminal_size_tracks_pty_resizes_and_falls_back_for_non_terminals() -> io::Result<()> {");
  ("src/cwd_prompt.rs", 35, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum CwdPromptAction {");
  ("src/cwd_prompt.rs", 57, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum CwdSelection {");
  ("src/cwd_prompt.rs", 65, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum CwdPromptOutcome {");
  ("src/daemon_startup.rs", 38, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/daemon_startup.rs", 57, "cfg", "#[cfg(not(target_os = \"linux\"))]", "{");
  ("src/daemon_startup.rs", 64, "cfg", "#[cfg(any(windows, test))]", "pub(super) const ELEVATED_LAUNCH_WARNING: &str = \"Running as administrator: shared background server disabled. To enable it, restart Codex i");
  ("src/daemon_startup.rs", 67, "derive", "#[derive(Debug, thiserror::Error)]", "pub(super) struct CompatibilityError {");
  ("src/daemon_startup.rs", 68, "error", "#[error(\"Cannot use the shared background server: {reason}.\\n{FAILURE_HINT}\")]", "pub(super) struct CompatibilityError {");
  ("src/daybreak.rs", 63, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum Notice {");
  ("src/debug_config.rs", 1039, "cfg", "#[cfg(not(windows))]", "insta::assert_snapshot!(\"debug_config_requirement_sources\", rendered.as_str());");
  ("src/debug_config.rs", 1168, "cfg", "#[cfg(not(windows))]", "insta::assert_snapshot!(");
  ("src/device_login.rs", 22, "allow", "#[allow(clippy::print_stdout)]", "pub(crate) async fn config_server_login_method(");
  ("src/diff_render.rs", 112, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum DiffLineType {");
  ("src/diff_render.rs", 126, "derive", "#[derive(Clone, Copy, Debug)]", "enum DiffTheme {");
  ("src/diff_render.rs", 133, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum DiffColorLevel {");
  ("src/diff_render.rs", 151, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum RichDiffColorLevel {");
  ("src/diff_render.rs", 176, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "struct ResolvedDiffBackgrounds {");
  ("src/diff_render.rs", 187, "derive", "#[derive(Clone, Copy, Debug)]", "pub(crate) struct DiffRenderStyleContext {");
  ("src/dot/cell.rs", 46, "derive", "#[derive(Debug)]", "pub(crate) struct TypingIndicator {");
  ("src/dot/irc.rs", 84, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum QuoteStyle {");
  ("src/dot/irc.rs", 91, "derive", "#[derive(PartialEq, Eq)]", "pub(crate) enum ReplyLabel {");
  ("src/dot/irc.rs", 98, "derive", "#[derive(Clone)]", "pub(crate) struct ReactionSpinner {");
  ("src/dot/irc.rs", 119, "derive", "#[derive(PartialEq, Eq)]", "pub(crate) enum ReactionStatus {");
  ("src/dot/irc.rs", 126, "derive", "#[derive(PartialEq, Eq)]", "pub(crate) struct DotMessageCell {");
  ("src/dot/live.rs", 27, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum Activity {");
  ("src/dot/live.rs", 75, "derive", "#[derive(Default, Clone)]", "pub(crate) struct Offsets {");
  ("src/dot/live.rs", 92, "derive", "#[derive(Deserialize)]", "pub(crate) struct AddedMessage {");
  ("src/dot/live.rs", 94, "serde", "#[serde(skip)]", "pub hide_indicator: bool,");
  ("src/dot/live.rs", 99, "serde", "#[serde(skip)]", "pub body: Option<Box<super::transport::Message>>,");
  ("src/dot/mod.rs", 23, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum OpenOrigin {");
  ("src/dot/mod.rs", 118, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ReplyFocus {");
  ("src/dot/session.rs", 17, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(crate) struct Link {");
  ("src/dot/transport/automation.rs", 11, "derive", "#[derive(Clone, Deserialize, PartialEq, Eq, Hash)]", "pub(crate) struct Id(String);");
  ("src/dot/transport/automation.rs", 14, "derive", "#[derive(Clone, PartialEq, Eq)]", "pub(crate) struct Label {");
  ("src/dot/transport/automation.rs", 24, "derive", "#[derive(Clone)]", "pub(crate) enum Lookup {");
  ("src/dot/transport/automation.rs", 70, "derive", "#[derive(Deserialize)]", "struct Page {");
  ("src/dot/transport/automation.rs", 76, "derive", "#[derive(Deserialize)]", "struct Task {");
  ("src/dot/transport/catalog.rs", 5, "derive", "#[derive(Clone, Deserialize)]", "pub(crate) struct Entry {");
  ("src/dot/transport/catalog.rs", 47, "derive", "#[derive(Default)]", "pub(crate) struct Catalog {");
  ("src/dot/transport/catalog.rs", 55, "derive", "#[derive(Deserialize)]", "struct Primary {");
  ("src/dot/transport/catalog.rs", 66, "derive", "#[derive(Deserialize)]", "struct CatalogPage {");
  ("src/dot/transport.rs", 6, "path", "#[path = \"upload.rs\"]", "mod upload;");
  ("src/dot/transport.rs", 44, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) struct LoginChanged;");
  ("src/dot/transport.rs", 45, "error", "#[error(\"The signed-in account changed. Reopen /dot\")]", "pub(crate) struct LoginChanged;");
  ("src/dot/transport.rs", 48, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) struct RoomUnavailable(&'static str);");
  ("src/dot/transport.rs", 49, "error", "#[error(\"{0}\")]", "pub(crate) struct RoomUnavailable(&'static str);");
  ("src/dot/transport.rs", 52, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) struct ResponseError(pub axum::http::StatusCode);");
  ("src/dot/transport.rs", 53, "error", "#[error(\"Dot messaging returned HTTP {0}\")]", "pub(crate) struct ResponseError(pub axum::http::StatusCode);");
  ("src/dot/transport.rs", 56, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) enum ReactionDelivery {");
  ("src/dot/transport.rs", 62, "derive", "#[derive(Clone, Deserialize)]", "pub(crate) struct Profile {");
  ("src/dot/transport.rs", 69, "derive", "#[derive(Deserialize)]", "struct Member {");
  ("src/dot/transport.rs", 75, "derive", "#[derive(Deserialize)]", "pub(crate) struct Receipt {");
  ("src/dot/transport.rs", 82, "derive", "#[derive(Deserialize)]", "struct RoomReceipt {");
  ("src/dot/transport.rs", 89, "derive", "#[derive(Deserialize)]", "struct Room {");
  ("src/dot/transport.rs", 95, "serde", "#[serde(default)]", "read_receipts: Vec<RoomReceipt>,");
  ("src/dot/transport.rs", 100, "derive", "#[derive(Clone, Default, Deserialize, PartialEq, Eq)]", "pub(crate) struct Content {");
  ("src/dot/transport.rs", 103, "serde", "#[serde(default, deserialize_with = \"deserialize_attachments\")]", "pub attachments: Vec<Attachment>,");
  ("src/dot/transport.rs", 107, "derive", "#[derive(Clone, Default, Deserialize, PartialEq, Eq)]", "pub(crate) struct FileInfo {");
  ("src/dot/transport.rs", 109, "serde", "#[serde(default, deserialize_with = \"optional_file_field\")]", "pub mime_type: Option<String>,");
  ("src/dot/transport.rs", 111, "serde", "#[serde(default, deserialize_with = \"optional_file_field\")]", "pub name: Option<String>,");
  ("src/dot/transport.rs", 125, "derive", "#[derive(Clone, PartialEq, Eq, Deserialize)]", "pub(crate) enum Attachment {");
  ("src/dot/transport.rs", 126, "serde", "#[serde(tag = \"type\", rename_all = \"snake_case\")]", "pub(crate) enum Attachment {");
  ("src/dot/transport.rs", 131, "serde", "#[serde(skip)]", "preview: Option<Preview>,");
  ("src/dot/transport.rs", 137, "serde", "#[serde(skip)]", "Automation {");
  ("src/dot/transport.rs", 142, "serde", "#[serde(other)]", "Other,");
  ("src/dot/transport.rs", 205, "derive", "#[derive(Clone, Deserialize, PartialEq, Eq)]", "pub(crate) struct ReplyTo {");
  ("src/dot/transport.rs", 207, "serde", "#[serde(skip)]", "pub composer_author: Option<String>,");
  ("src/dot/transport.rs", 209, "serde", "#[serde(skip)]", "pub composer_root: Option<String>,");
  ("src/dot/transport.rs", 212, "serde", "#[serde(default)]", "pub message: Option<ReplyPreview>,");
  ("src/dot/transport.rs", 216, "derive", "#[derive(Clone, Deserialize, PartialEq, Eq)]", "pub(crate) struct ReplyPreview {");
  ("src/dot/transport.rs", 224, "derive", "#[derive(Clone, Deserialize, PartialEq, Eq)]", "pub(crate) struct Message {");
  ("src/dot/transport.rs", 234, "serde", "#[serde(default)]", "pub content: Content,");
  ("src/dot/transport.rs", 253, "derive", "#[derive(Deserialize)]", "pub(crate) struct Page {");
  ("src/dot/transport.rs", 277, "derive", "#[derive(PartialEq, Eq)]", "enum Viewer {");
  ("src/dot/transport.rs", 283, "derive", "#[derive(Clone)]", "pub(crate) struct Client {");
  ("src/dot/transport.rs", 590, "derive", "#[derive(Deserialize)]", "struct Socket {");
  ("src/dot/transport.rs", 623, "derive", "#[derive(Deserialize)]", "struct ViewerRoom {");
  ("src/dot/typing.rs", 18, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(crate) struct Label {");
  ("src/dot/typing.rs", 24, "derive", "#[derive(Deserialize)]", "struct Progress {");
  ("src/dot/typing.rs", 91, "derive", "#[derive(Default)]", "pub(crate) struct State {");
  ("src/dot/upload.rs", 20, "derive", "#[derive(Clone)]", "pub(crate) struct Preview {");
  ("src/dot/upload.rs", 44, "derive", "#[derive(Clone)]", "pub(crate) enum ReceivedFile {");
  ("src/dot/upload.rs", 54, "derive", "#[derive(Clone)]", "pub(crate) struct PreviewDecoder(std::sync::Arc<tokio::sync::Semaphore>);");
  ("src/dot/upload.rs", 93, "derive", "#[derive(Clone)]", "pub(crate) struct UploadedImage {");
  ("src/dot/upload.rs", 99, "derive", "#[derive(Deserialize)]", "struct UploadResponse {");
  ("src/dot/upload.rs", 257, "derive", "#[derive(Deserialize)]", "struct Location {");
  ("src/dynamic_tools.rs", 83, "path", "#[path = \"dynamic_tools_response.rs\"]", "mod response;");
  ("src/dynamic_tools.rs", 102, "derive", "#[derive(Deserialize)]", "struct ListArguments {");
  ("src/dynamic_tools.rs", 103, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct ListArguments {");
  ("src/dynamic_tools.rs", 109, "derive", "#[derive(Deserialize)]", "struct ReadArguments {");
  ("src/dynamic_tools.rs", 110, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct ReadArguments {");
  ("src/dynamic_tools.rs", 119, "derive", "#[derive(Deserialize)]", "struct CreateArguments {");
  ("src/dynamic_tools.rs", 120, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct CreateArguments {");
  ("src/dynamic_tools.rs", 127, "derive", "#[derive(Deserialize)]", "struct ForkArguments {");
  ("src/dynamic_tools.rs", 128, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct ForkArguments {");
  ("src/dynamic_tools.rs", 133, "derive", "#[derive(Deserialize)]", "struct SendArguments {");
  ("src/dynamic_tools.rs", 134, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct SendArguments {");
  ("src/dynamic_tools.rs", 141, "derive", "#[derive(Deserialize)]", "struct ArchiveArguments {");
  ("src/dynamic_tools.rs", 142, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct ArchiveArguments {");
  ("src/dynamic_tools.rs", 148, "derive", "#[derive(Deserialize)]", "struct TitleArguments {");
  ("src/dynamic_tools.rs", 149, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct TitleArguments {");
  ("src/dynamic_tools.rs", 155, "derive", "#[derive(Deserialize)]", "struct WaitArguments {");
  ("src/dynamic_tools.rs", 156, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct WaitArguments {");
  ("src/dynamic_tools.rs", 162, "derive", "#[derive(Deserialize)]", "struct WaitTarget {");
  ("src/dynamic_tools.rs", 163, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct WaitTarget {");
  ("src/dynamic_tools.rs", 304, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum ToolOrigin<'a> {");
  ("src/dynamic_tools_mcp.rs", 54, "derive", "#[derive(Clone)]", "pub(crate) enum ThreadToolTransport {");
  ("src/dynamic_tools_mcp.rs", 110, "derive", "#[derive(Clone)]", "pub(crate) struct McpConfig {");
  ("src/dynamic_tools_mcp.rs", 282, "derive", "#[derive(Clone)]", "struct DynamicToolMcpHandler {");
  ("src/empty_state_animation/geometry.rs", 18, "expect", "#[expect( clippy::expect_used, reason = \"coordinates come only from the embedded, reference-tested SVG paths\" )]", "fn number(&mut self) -> f64 {");
  ("src/empty_state_animation/lighting.rs", 5, "derive", "#[derive(Clone, PartialEq)]", "pub(super) struct Lighting {");
  ("src/empty_state_animation/policy.rs", 7, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum Presentation {");
  ("src/empty_state_animation/renderer.rs", 28, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq)]", "pub(super) struct Cell {");
  ("src/empty_state_animation.rs", 39, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum ComposerState {");
  ("src/empty_state_animation.rs", 45, "derive", "#[derive(Default)]", "pub(crate) struct EmptyStateAnimation {");
  ("src/exec_cell/live_output.rs", 19, "derive", "#[derive(Clone, Debug, Default)]", "pub(super) struct LiveCommandOutput {");
  ("src/exec_cell/live_output.rs", 141, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct PendingLine {");
  ("src/exec_cell/live_output.rs", 191, "derive", "#[derive(Clone, Debug, Default)]", "struct LiveCommandOutputLine {");
  ("src/exec_cell/model.rs", 21, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct CommandOutput {");
  ("src/exec_cell/model.rs", 86, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ExecCall {");
  ("src/exec_cell/model.rs", 98, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ExecCell {");
  ("src/exec_cell/render.rs", 112, "derive", "#[derive(Clone)]", "pub(crate) struct OutputLines {");
  ("src/exec_cell/render.rs", 845, "derive", "#[derive(Clone, Copy)]", "struct PrefixedBlock {");
  ("src/exec_cell/render.rs", 866, "derive", "#[derive(Clone, Copy)]", "struct ExecDisplayLayout {");
  ("src/experimental_features.rs", 106, "derive", "#[derive(Debug)]", "pub(crate) struct FeatureWriteResult {");
  ("src/external_agent_config_migration/flow.rs", 34, "derive", "#[derive(Default)]", "struct ExternalAgentConfigDetection {");
  ("src/external_agent_config_migration/mod.rs", 26, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum ExternalAgentConfigMigrationOutcome {");
  ("src/external_agent_config_migration/mod.rs", 32, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum FocusArea {");
  ("src/external_agent_config_migration/mod.rs", 38, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum ActionMenuOption {");
  ("src/external_agent_config_migration/mod.rs", 57, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum MigrationView {");
  ("src/external_agent_config_migration/mod.rs", 63, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "struct MigrationSelection {");
  ("src/external_agent_config_migration/mod.rs", 75, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum RenderLineKind {");
  ("src/external_agent_config_migration/mod.rs", 761, "cfg", "#[cfg(windows)]", "fn sample_project_root() -> PathBuf {");
  ("src/external_agent_config_migration/mod.rs", 766, "cfg", "#[cfg(not(windows))]", "fn sample_project_root() -> PathBuf {");
  ("src/external_agent_config_migration/mod.rs", 886, "cfg", "#[cfg(windows)]", "assert_snapshot!(");
  ("src/external_agent_config_migration/mod.rs", 891, "cfg", "#[cfg(not(windows))]", "assert_snapshot!(\"external_agent_config_migration_customize\", rendered);");
  ("src/external_agent_config_migration/mod.rs", 933, "cfg", "#[cfg(windows)]", "assert_snapshot!(");
  ("src/external_agent_config_migration/mod.rs", 938, "cfg", "#[cfg(not(windows))]", "assert_snapshot!(\"external_agent_config_migration_customize_action\", rendered);");
  ("src/external_agent_config_migration/model.rs", 5, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ExternalAgentConfigMigrationGroupModel {");
  ("src/external_agent_config_migration/source.rs", 25, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ExternalAgentConfigMigrationSource {");
  ("src/external_editor.rs", 7, "cfg", "#[cfg(windows)]", "use codex_protocol::permissions::FileSystemPath;");
  ("src/external_editor.rs", 11, "cfg", "#[cfg(windows)]", "use codex_protocol::permissions::FileSystemSpecialPath;");
  ("src/external_editor.rs", 19, "derive", "#[derive(Debug, Error)]", "pub(crate) enum EditorError {");
  ("src/external_editor.rs", 21, "error", "#[error(\"neither VISUAL nor EDITOR is set\")]", "MissingEditor,");
  ("src/external_editor.rs", 23, "cfg", "#[cfg(not(windows))]", "ParseFailed,");
  ("src/external_editor.rs", 24, "error", "#[error(\"failed to parse editor command\")]", "ParseFailed,");
  ("src/external_editor.rs", 26, "error", "#[error(\"editor command is empty\")]", "EmptyCommand,");
  ("src/external_editor.rs", 32, "cfg", "#[cfg(windows)]", "fn resolve_windows_program(program: &str) -> std::path::PathBuf {");
  ("src/external_editor.rs", 46, "cfg", "#[cfg(windows)]", "{");
  ("src/external_editor.rs", 50, "cfg", "#[cfg(not(windows))]", "{");
  ("src/external_editor.rs", 69, "cfg", "#[cfg(windows)]", "let windows_temporary_roots = if !file_system_policy.has_full_disk_write_access()");
  ("src/external_editor.rs", 139, "cfg", "#[cfg(windows)]", "let is_writable = is_writable");
  ("src/external_editor.rs", 189, "cfg", "#[cfg(any(target_os = \"macos\", target_os = \"linux\"))]", "let project_codex_home = cwd.join(\".codex\");");
  ("src/external_editor.rs", 195, "cfg", "#[cfg(any(target_os = \"macos\", target_os = \"linux\"))]", "candidate_homes.push(&project_codex_home);");
  ("src/external_editor.rs", 206, "cfg", "#[cfg(windows)]", "{");
  ("src/external_editor.rs", 211, "cfg", "#[cfg(not(windows))]", "{");
  ("src/external_editor.rs", 240, "cfg", "#[cfg(unix)]", "use tempfile::tempdir;");
  ("src/external_editor.rs", 272, "serial", "#[serial]", "fn resolve_editor_prefers_visual() {");
  ("src/external_editor.rs", 284, "serial", "#[serial]", "fn resolve_editor_errors_when_unset() {");
  ("src/external_editor.rs", 298, "cfg", "#[cfg(unix)]", "async fn run_editor_returns_updated_content() {");
  ("src/file_search.rs", 52, "expect", "#[expect(clippy::unwrap_used)]", "let mut st = self.state.lock().unwrap();");
  ("src/file_search.rs", 60, "expect", "#[expect(clippy::unwrap_used)]", "let mut st = self.state.lock().unwrap();");
  ("src/file_search.rs", 116, "expect", "#[expect(clippy::unwrap_used)]", "let st = self.state.lock().unwrap();");
  ("src/footer_hint.rs", 52, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum HintFocus {");
  ("src/get_git_diff.rs", 835, "cfg", "#[cfg(unix)]", "async fn subdirectory_diff_matches_worktree_root() {");
  ("src/get_git_diff.rs", 898, "cfg", "#[cfg(unix)]", "async fn get_git_diff_does_not_fetch_missing_blobs() {");
  ("src/get_git_diff.rs", 926, "cfg", "#[cfg(unix)]", "async fn get_git_diff_does_not_execute_configured_filters_fsmonitor_or_hooks() {");
  ("src/get_git_diff.rs", 1015, "cfg", "#[cfg(unix)]", "async fn get_git_diff_does_not_execute_helpers_while_checking_dirty_submodules() {");
  ("src/get_git_diff.rs", 1148, "cfg", "#[cfg(unix)]", "fn write_marker_helper(path: &Path) {");
  ("src/git_action_directives.rs", 11, "derive", "#[derive(Clone, Debug, Eq, Hash, PartialEq)]", "pub(crate) enum GitActionDirective {");
  ("src/git_action_directives.rs", 44, "derive", "#[derive(Debug, Eq, PartialEq)]", "pub(crate) struct ParsedAssistantMarkdown {");
  ("src/goal_files.rs", 25, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct GoalDraft {");
  ("src/history_cell/activity_details.rs", 13, "derive", "#[derive(Debug, Default, Clone)]", "pub(crate) struct ActivityDetails {");
  ("src/history_cell/activity_group.rs", 10, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ActivityGroup<T> {");
  ("src/history_cell/activity_preview.rs", 10, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ActivityDisclosure {");
  ("src/history_cell/approvals.rs", 25, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum ReviewDecision {");
  ("src/history_cell/approvals.rs", 40, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum ApprovalDecisionSubject {");
  ("src/history_cell/approvals.rs", 267, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum ApprovalDecisionActor {");
  ("src/history_cell/base.rs", 7, "derive", "#[derive(Debug)]", "pub(crate) struct PlainHistoryCell {");
  ("src/history_cell/base.rs", 38, "derive", "#[derive(Debug)]", "pub(crate) struct LabeledToolCell<C = PlainHistoryCell> {");
  ("src/history_cell/base.rs", 66, "derive", "#[derive(Debug)]", "pub(crate) struct WebHyperlinkHistoryCell {");
  ("src/history_cell/base.rs", 114, "derive", "#[derive(Debug)]", "pub(crate) struct PrefixedWrappedHistoryCell {");
  ("src/history_cell/base.rs", 161, "derive", "#[derive(Debug)]", "pub(crate) struct CompositeHistoryCell {");
  ("src/history_cell/computer_activity.rs", 9, "derive", "#[derive(Debug)]", "pub(crate) struct ComputerActivityCell {");
  ("src/history_cell/delivered_prompt.rs", 8, "derive", "#[derive(Debug)]", "pub(crate) struct DeliveredPromptCell {");
  ("src/history_cell/dynamic.rs", 22, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct DynamicToolCallCell {");
  ("src/history_cell/dynamic.rs", 28, "derive", "#[derive(Debug)]", "struct DynamicToolCallData {");
  ("src/history_cell/exec.rs", 11, "derive", "#[derive(Debug)]", "pub(crate) struct UnifiedExecInteractionCell {");
  ("src/history_cell/exec.rs", 130, "derive", "#[derive(Debug)]", "struct UnifiedExecProcessesCell {");
  ("src/history_cell/exec.rs", 141, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct UnifiedExecProcessDetails {");
  ("src/history_cell/hook_cell.rs", 26, "derive", "#[derive(Debug)]", "pub(crate) struct HookCell {");
  ("src/history_cell/hook_cell.rs", 46, "derive", "#[derive(Debug)]", "struct HookRunCell {");
  ("src/history_cell/hook_cell.rs", 56, "derive", "#[derive(Debug)]", "enum HookRunState {");
  ("src/history_cell/markdown_render_cache.rs", 8, "derive", "#[derive(Debug, Default)]", "pub(super) struct MarkdownRenderCache {");
  ("src/history_cell/markdown_render_cache.rs", 13, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) struct MarkdownRenderCacheKey {");
  ("src/history_cell/mcp.rs", 14, "path", "#[path = \"mcp_result.rs\"]", "mod result;");
  ("src/history_cell/mcp.rs", 17, "path", "#[path = \"mcp_preview.rs\"]", "mod preview;");
  ("src/history_cell/mcp.rs", 20, "path", "#[path = \"mcp_active.rs\"]", "mod active;");
  ("src/history_cell/mcp.rs", 24, "path", "#[path = \"computer_activity.rs\"]", "mod computer_activity;");
  ("src/history_cell/mcp.rs", 57, "derive", "#[derive(Debug)]", "pub(crate) struct McpToolCallCell {");
  ("src/history_cell/mcp.rs", 69, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct McpInvocation {");
  ("src/history_cell/mcp.rs", 83, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "enum McpToolCallRenderMode {");
  ("src/history_cell/mcp.rs", 91, "derive", "#[derive(serde::Deserialize)]", "struct NodeReplExecOutput {");
  ("src/history_cell/mcp.rs", 659, "derive", "#[derive(Debug)]", "pub(crate) struct McpInventoryLoadingCell {");
  ("src/history_cell/mcp_active.rs", 13, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct ActiveMcpCalls(Arc<RwLock<Vec<McpToolCallCell>>>);");
  ("src/history_cell/mcp_result.rs", 18, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "pub(super) enum McpResultKind {");
  ("src/history_cell/mcp_result.rs", 24, "derive", "#[derive(Debug)]", "pub(super) struct McpToolResult {");
  ("src/history_cell/mcp_result.rs", 31, "derive", "#[derive(Debug)]", "pub(super) struct McpContentBlock {");
  ("src/history_cell/mcp_result.rs", 39, "derive", "#[derive(Debug)]", "enum McpContentDisplay {");
  ("src/history_cell/messages.rs", 20, "derive", "#[derive(Debug)]", "pub(crate) struct UserHistoryCell {");
  ("src/history_cell/messages.rs", 29, "derive", "#[derive(Debug, Default)]", "pub(crate) struct UserMessagePresentation {");
  ("src/history_cell/messages.rs", 35, "derive", "#[derive(Debug, Default)]", "enum UserMessageKind {");
  ("src/history_cell/messages.rs", 37, "default", "#[default]", "Typed,");
  ("src/history_cell/messages.rs", 364, "derive", "#[derive(Debug)]", "pub(crate) struct ReasoningSummaryCell {");
  ("src/history_cell/messages.rs", 466, "derive", "#[derive(Debug)]", "pub(crate) struct AgentMessageCell {");
  ("src/history_cell/messages.rs", 571, "derive", "#[derive(Debug)]", "pub(crate) struct PendingAgentMessageCell(pub(crate) (String, String));");
  ("src/history_cell/messages.rs", 602, "derive", "#[derive(Debug)]", "pub(crate) struct AgentMarkdownCell {");
  ("src/history_cell/messages.rs", 832, "derive", "#[derive(Debug, Eq)]", "pub(crate) struct StreamingAgentTailCell {");
  ("src/history_cell/mod.rs", 153, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq, serde::Serialize)]", "test,");
  ("src/history_cell/mod.rs", 160, "serde", "#[serde(rename = \"standard\")]", "Rich,");
  ("src/history_cell/mod.rs", 162, "serde", "#[serde(rename = \"raw\")]", "Raw,");
  ("src/history_cell/mod.rs", 249, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "fn compact_hyperlink_lines(&self, width: u16) -> Vec<HyperlinkLine> {");
  ("src/history_cell/notices.rs", 10, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "const RECAP_HEADING: &str = \"Conversation recap\";");
  ("src/history_cell/notices.rs", 13, "cfg_attr", "#[cfg_attr(debug_assertions, allow(dead_code))]", "pub(crate) struct UpdateAvailableHistoryCell {");
  ("src/history_cell/notices.rs", 14, "derive", "#[derive(Debug)]", "pub(crate) struct UpdateAvailableHistoryCell {");
  ("src/history_cell/notices.rs", 20, "cfg_attr", "#[cfg_attr(debug_assertions, allow(dead_code))]", "impl UpdateAvailableHistoryCell {");
  ("src/history_cell/notices.rs", 146, "derive", "#[derive(Debug)]", "pub(crate) struct SafetyAccessBlockCell {");
  ("src/history_cell/notices.rs", 280, "derive", "#[derive(Debug, Eq, PartialEq)]", "pub(crate) struct DeprecationNoticeCell {");
  ("src/history_cell/notices.rs", 352, "derive", "#[derive(Debug)]", "pub(crate) struct InterruptionNotice(pub(crate) Option<String>);");
  ("src/history_cell/notices.rs", 377, "derive", "#[derive(Debug)]", "pub(crate) struct ThreadRecapLoadingCell {");
  ("src/history_cell/notices.rs", 423, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "pub(crate) struct ThreadRecapHistoryCell {");
  ("src/history_cell/notices.rs", 424, "derive", "#[derive(Debug)]", "pub(crate) struct ThreadRecapHistoryCell {");
  ("src/history_cell/notices.rs", 430, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "impl ThreadRecapHistoryCell {");
  ("src/history_cell/patches.rs", 23, "derive", "#[derive(Debug)]", "pub(crate) struct PatchHistoryCell {");
  ("src/history_cell/patches.rs", 104, "derive", "#[derive(Debug)]", "pub(crate) struct PatchFailureCell {");
  ("src/history_cell/patches.rs", 182, "derive", "#[derive(Debug)]", "pub(crate) struct ViewImageHistoryCell {");
  ("src/history_cell/patches.rs", 353, "derive", "#[derive(Debug)]", "pub(crate) struct ImageGenerationHistoryCell {");
  ("src/history_cell/patches.rs", 371, "derive", "#[derive(Debug, Default)]", "pub(crate) struct PendingGeneratedImages(HashMap<String, Vec<ImageGenerationHistoryCell>>);");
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

(* #[path = ".."] module redirects, in source order: the
   custom-terminal test directory, dot upload, dynamic
   tools response and the four history-cell mcp parts. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* thiserror Display formats, in source order. *)
let error_formats =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "error" then None
      else
        match A.classify attr with
        | A.Error_format fmt -> Some fmt
        | _ -> None)
    embodied_entries

(* cfg_attr gates: (condition, applied attribute).  All
   five apply allow(dead_code) -- under not(test) for the
   recap cells/heading (test builds read them) and under
   debug_assertions for the update-available cell. *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

(* #[serial] test fns: serial_test runs these one at a
   time because they mutate the VISUAL/EDITOR process
   environment. *)
let serial_test_fns =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head <> "serial" then None
      else
        let target = A.trim target in
        if A.starts_with "fn " target then
          let rest =
            String.sub target 3 (String.length target - 3)
          in
          (match String.index_opt rest '(' with
           | Some i -> Some (String.sub rest 0 i)
           | None -> Some rest)
        else None)
    embodied_entries

(* clap(skip) fields in this chunk: the final Cli field
   round forty stopped before. *)
let clap_skip_fields =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head = "clap"
         && (match A.classify attr with
             | A.Clap_directives ds -> List.mem "skip" ds
             | _ -> false)
      then Some (B.field_name target)
      else None)
    embodied_entries

(* serde directive census for this chunk: bare directive
   names (skip / default / other / deny_unknown_fields)
   and key = "value" directives (tag / rename_all /
   rename / deserialize_with), counted over the split
   directive lists. *)
let serde_directive_name directive =
  let directive = A.trim directive in
  match String.index_opt directive ' ' with
  | Some i -> String.sub directive 0 i
  | None -> directive

let count_serde_directive name =
  List.fold_left
    (fun acc (_, _, head, attr, _) ->
      if head <> "serde" then acc
      else
        match A.classify attr with
        | A.Serde_directives ds ->
            acc
            + List.length
                (List.filter
                   (fun d -> serde_directive_name d = name)
                   ds)
        | _ -> acc)
    0 embodied_entries

(* serde rename pairs (variant -> wire name) and the
   deserialize_with functions, in source order. *)
let serde_rename_pairs =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "serde" then None
      else
        match B.directive_values attr "rename" with
        | name :: _ ->
            Some (A.default_variant_name target, name)
        | [] -> None)
    embodied_entries

let serde_deserialize_with =
  List.concat_map
    (fun (_, _, head, attr, _) ->
      if head <> "serde" then []
      else B.directive_values attr "deserialize_with")
    embodied_entries

let attribute_cli_history_cell_pin =
  List.length embodied_entries = 350
  && count_head "derive" = 185 && count_head "cfg" = 107 && count_head "serde" = 25 && count_head "path" = 7 && count_head "error" = 7 && count_head "allow" = 5 && count_head "cfg_attr" = 5 && count_head "expect" = 4 && count_head "default" = 2 && count_head "serial" = 2 && count_head "clap" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && A.classify "#[serial]" = A.Serial_test None
  && A.classify "#[cfg_attr(not(test), allow(dead_code))]"
     = A.Cfg_attr_gate ("not(test)", "allow(dead_code)")
  && embodied_default_variants = [ "NotStarted"; "Typed" ]
  && clap_skip_fields = [ "config_overrides" ]
  && path_redirects = [ "custom_terminal/tests"; "upload.rs"; "dynamic_tools_response.rs"; "mcp_result.rs"; "mcp_preview.rs"; "mcp_active.rs"; "computer_activity.rs" ]
  && error_formats = [ "Cannot use the shared background server: {reason}.\\n{FAILURE_HINT}"; "The signed-in account changed. Reopen /dot"; "{0}"; "Dot messaging returned HTTP {0}"; "neither VISUAL nor EDITOR is set"; "failed to parse editor command"; "editor command is empty" ]
  && cfg_attr_gates = [ ("not(test)", "allow(dead_code)"); ("debug_assertions", "allow(dead_code)"); ("debug_assertions", "allow(dead_code)"); ("not(test)", "allow(dead_code)"); ("not(test)", "allow(dead_code)") ]
  && serial_test_fns = [ "resolve_editor_prefers_visual"; "resolve_editor_errors_when_unset" ]
  && serde_rename_pairs = [ ("Rich", "standard"); ("Raw", "raw") ]
  && serde_deserialize_with = [ "deserialize_attachments"; "optional_file_field"; "optional_file_field" ]
  && count_serde_directive "skip" = 6
  && count_serde_directive "default" = 6
  && count_serde_directive "other" = 1
  && count_serde_directive "tag" = 1
  && count_serde_directive "rename_all" = 10
  && count_serde_directive "deny_unknown_fields" = 9
