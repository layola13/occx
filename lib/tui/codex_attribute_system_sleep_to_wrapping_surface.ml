(* Attribute semantics surface: fifth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-three).  Upstream codex-rs/tui at 52baeae.
   This chunk exhausts the production-semantic layer: the
   remaining 556 production-semantic attribute occurrences
   in path order after round forty-two's system_sleep.rs
   macos cfg (system_sleep.rs:67 cfg ..
   wrapping.rs:1420 allow(private_bounds)), where
   production-semantic means a non-test file, a
   non-test-harness head, and not a pure test gate
   (cfg(test) / cfg(all(test, ..)) / cfg_attr(test, ..) /
   path to a *_tests.rs, tests.rs, *_test_support.rs or
   tests/ file, inner #![cfg(test)] included) -- so
   production-semantic eligible remaining goes 556 -> 0
   of 2,656.  The chunk then opens the next layer, the
   test-harness / test-gate occurrences, with its first
   144 in path order (activation_key_guard.rs cfg(test)
   .. analytics/plot_tests.rs:400 #[test]), for 700
   embodied in all.  Each entry carries source, line,
   head, full attribute text (whitespace-collapsed) and
   target line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect,
   including the new Test_harness effect for #[test] /
   #[tokio::test] (with its runtime arguments, e.g.
   start_paused).  ococ overlap: registry only, no
   replacement. *)

module A = Codex_attribute_activation_to_app_event_surface
module B = Codex_attribute_app_event_to_cli_surface
module C = Codex_attribute_cli_to_history_cell_surface

type entry = string * int * string * string * string

(* The production-semantic tail: system_sleep.rs ..
   wrapping.rs, exhausting that layer. *)
let production_entries : entry list =
  [
  ("src/system_sleep.rs", 67, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/system_sleep.rs", 73, "cfg", "#[cfg(not(target_os = \"macos\"))]", "self.state().first");
  ("src/system_sleep.rs", 78, "cfg", "#[cfg(any(test, target_os = \"linux\", target_os = \"windows\"))]", "pub(crate) fn publish(app_event_tx: &SystemSleepSender) {");
  ("src/system_sleep.rs", 87, "cfg", "#[cfg(target_os = \"linux\")]", "mod linux;");
  ("src/system_sleep.rs", 89, "cfg", "#[cfg(target_os = \"macos\")]", "mod macos;");
  ("src/system_sleep.rs", 91, "cfg", "#[cfg(all(target_os = \"windows\", not(test)))]", "mod windows;");
  ("src/system_sleep.rs", 94, "cfg", "#[cfg(all( not(any(target_os = \"linux\", target_os = \"macos\")), any(test, not(target_os = \"windows\")) ))]", "mod fallback {");
  ("src/system_sleep.rs", 101, "derive", "#[derive(Default)]", "pub(crate) struct SystemSleepMonitor;");
  ("src/system_sleep.rs", 109, "cfg", "#[cfg(all( not(any(target_os = \"linux\", target_os = \"macos\")), any(test, not(target_os = \"windows\")) ))]", "use fallback as platform;");
  ("src/system_sleep.rs", 114, "cfg", "#[cfg(target_os = \"linux\")]", "use linux as platform;");
  ("src/system_sleep.rs", 116, "cfg", "#[cfg(target_os = \"macos\")]", "use macos as platform;");
  ("src/system_sleep.rs", 118, "cfg", "#[cfg(all(target_os = \"windows\", not(test)))]", "use windows as platform;");
  ("src/system_sleep.rs", 121, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) use platform::Control;");
  ("src/system_sleep.rs", 123, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) use platform::VoiceSession;");
  ("src/table_detect.rs", 87, "inline", "#[inline]", "pub(crate) fn is_table_header_line(line: &str) -> bool {");
  ("src/table_detect.rs", 94, "inline", "#[inline]", "fn is_table_delimiter_segment(segment: &str) -> bool {");
  ("src/table_detect.rs", 107, "inline", "#[inline]", "pub(crate) fn is_table_delimiter_line(line: &str) -> bool {");
  ("src/table_detect.rs", 123, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum FenceKind {");
  ("src/table_detect.rs", 134, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct Fence {");
  ("src/table_detect.rs", 189, "inline", "#[inline]", "pub(crate) fn new() -> Self {");
  ("src/table_detect.rs", 202, "inline", "#[inline]", "pub(crate) fn kind(&self) -> FenceKind {");
  ("src/table_detect.rs", 213, "inline", "#[inline]", "fn parse_fence_marker(line: &str) -> Option<(char, usize)> {");
  ("src/table_detect.rs", 229, "inline", "#[inline]", "pub(crate) fn is_markdown_fence_info(trimmed_line: &str, marker_len: usize) -> bool {");
  ("src/table_detect.rs", 242, "inline", "#[inline]", "pub(crate) fn strip_blockquote_prefix(line: &str) -> &str {");
  ("src/task_mentions.rs", 38, "derive", "#[derive(Clone, derive_more::Debug, PartialEq, Eq)]", "pub(crate) struct TaskMention {");
  ("src/task_mentions.rs", 39, "debug", "#[debug(\"TaskMention({label_style:?})\")]", "pub(crate) struct TaskMention {");
  ("src/task_mentions.rs", 93, "derive", "#[derive(Default)]", "pub(crate) struct TaskSearch {");
  ("src/temporary_structured_request.rs", 33, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum TemporaryThreadKind {");
  ("src/terminal_capabilities/images.rs", 9, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum FullscreenGraphics {");
  ("src/terminal_capabilities/images.rs", 43, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum ImageProtocol {");
  ("src/terminal_capabilities/images.rs", 50, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum PetImageSupport {");
  ("src/terminal_capabilities/images.rs", 75, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum PetImageUnsupportedReason {");
  ("src/terminal_capabilities/keyboard_modes.rs", 39, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum VscodeDetection {");
  ("src/terminal_capabilities/keyboard_modes.rs", 57, "cfg", "#[cfg(not(unix))]", "pub(crate) fn detect_keyboard_enhancement_supported() -> bool {");
  ("src/terminal_capabilities/keyboard_modes.rs", 101, "cfg", "#[cfg(windows)]", "if std::io::IsTerminal::is_terminal(&std::io::stdin()) {");
  ("src/terminal_capabilities/keyboard_modes.rs", 122, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/terminal_capabilities/keyboard_modes.rs", 129, "cfg", "#[cfg(not(target_os = \"linux\"))]", "{");
  ("src/terminal_capabilities/keyboard_modes.rs", 135, "cfg", "#[cfg(target_os = \"linux\")]", "fn read_windows_vscode_detection() -> VscodeDetection {");
  ("src/terminal_capabilities/keyboard_modes.rs", 155, "cfg", "#[cfg(any(target_os = \"linux\", all(test, unix)))]", "fn read_windows_vscode_detection_with_timeout(");
  ("src/terminal_capabilities/keyboard_modes.rs", 331, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct ResetKeyboardEnhancementFlags;");
  ("src/terminal_capabilities/keyboard_modes.rs", 339, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> std::io::Result<()> {");
  ("src/terminal_capabilities/keyboard_modes.rs", 347, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/terminal_capabilities/keyboard_modes.rs", 353, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct EnableModifyOtherKeys;");
  ("src/terminal_capabilities/keyboard_modes.rs", 361, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> std::io::Result<()> {");
  ("src/terminal_capabilities/keyboard_modes.rs", 369, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/terminal_capabilities/keyboard_modes.rs", 375, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) struct DisableModifyOtherKeys;");
  ("src/terminal_capabilities/keyboard_modes.rs", 383, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> std::io::Result<()> {");
  ("src/terminal_capabilities/keyboard_modes.rs", 391, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/terminal_capabilities/terminal_probe/startup_replay.rs", 6, "cfg", "#[cfg(unix)]", "pub(super) fn pending_color_replies(input: &[u8]) -> crossterm::event::PendingColorReplies {");
  ("src/terminal_capabilities/terminal_probe/startup_replay.rs", 46, "cfg", "#[cfg(unix)]", "fn complete_color_frame_end(input: &[u8]) -> Option<usize> {");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 178, "derive", "#[derive(Default)]", "struct BufferedConsoleInput {");
  ("src/terminal_capabilities/terminal_probe.rs", 16, "cfg", "#[cfg(unix)]", "mod startup_replay;");
  ("src/terminal_capabilities/terminal_probe.rs", 23, "cfg", "#[cfg(any(windows, test))]", "mod windows_replay;");
  ("src/terminal_capabilities/terminal_probe.rs", 24, "path", "#[path = \"terminal_probe/windows_replay.rs\"]", "mod windows_replay;");
  ("src/terminal_capabilities/terminal_probe.rs", 31, "cfg", "#[cfg(windows)]", "pub(crate) fn prepare_framed_paste() -> std::io::Result<Option<crossterm::event::Win32InputMode>> {");
  ("src/terminal_capabilities/terminal_probe.rs", 37, "cfg", "#[cfg(any(windows, test))]", "pub(crate) struct DefaultColors {");
  ("src/terminal_capabilities/terminal_probe.rs", 38, "derive", "#[derive(Debug, Clone, Copy, Eq, PartialEq)]", "pub(crate) struct DefaultColors {");
  ("src/terminal_capabilities/terminal_probe.rs", 46, "cfg", "#[cfg(unix)]", "fn alternate_scroll_report(input: &[u8]) -> Option<bool> {");
  ("src/terminal_capabilities/terminal_probe.rs", 55, "cfg", "#[cfg(unix)]", "fn find_device_status(buffer: &[u8]) -> Option<()> {");
  ("src/terminal_capabilities/terminal_probe.rs", 63, "cfg", "#[cfg(unix)]", "mod imp {");
  ("src/terminal_capabilities/terminal_probe.rs", 96, "derive", "#[derive(Debug, Default, Clone, Copy, Eq, PartialEq)]", "pub(crate) struct StartupProbe {");
  ("src/terminal_capabilities/terminal_probe.rs", 108, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "pub(crate) enum StartupKeyboardEnhancementProbe {");
  ("src/terminal_capabilities/terminal_probe.rs", 573, "derive", "#[derive(Debug, Clone, Copy, Eq, PartialEq)]", "enum KeyboardProbeState {");
  ("src/terminal_capabilities/terminal_probe.rs", 938, "cfg", "#[cfg(windows)]", "mod imp;");
  ("src/terminal_capabilities/terminal_probe.rs", 939, "path", "#[path = \"terminal_probe/windows.rs\"]", "mod imp;");
  ("src/terminal_capabilities/terminal_probe.rs", 942, "cfg", "#[cfg(any(unix, windows, test))]", "fn parse_osc_color(buffer: &[u8], slot: u8) -> Option<(u8, u8, u8)> {");
  ("src/terminal_capabilities/terminal_probe.rs", 953, "cfg", "#[cfg(any(unix, test))]", "fn parse_default_colors(buffer: &[u8]) -> Option<crate::terminal_palette::DefaultColors> {");
  ("src/terminal_capabilities/terminal_probe.rs", 964, "cfg", "#[cfg(any(unix, windows, test))]", "fn osc_payload_end(buffer: &[u8]) -> Option<(usize, usize)> {");
  ("src/terminal_capabilities/terminal_probe.rs", 977, "cfg", "#[cfg(any(unix, windows, test))]", "fn parse_osc_rgb(payload: &str) -> Option<(u8, u8, u8)> {");
  ("src/terminal_capabilities/terminal_probe.rs", 985, "cfg", "#[cfg(any(unix, windows, test))]", "fn find_subslice(haystack: &[u8], needle: &[u8]) -> Option<usize> {");
  ("src/terminal_capabilities/terminal_probe.rs", 992, "cfg", "#[cfg(any(unix, windows))]", "pub(crate) use imp::*;");
  ("src/terminal_capabilities/tmux.rs", 22, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum MouseCapture {");
  ("src/terminal_capabilities/tmux.rs", 24, "default", "#[default]", "Enabled,");
  ("src/terminal_capabilities/tmux.rs", 69, "cfg", "#[cfg(unix)]", "if let Ok(tmux) = std::env::var(\"TMUX\")");
  ("src/terminal_capabilities/tmux.rs", 92, "derive", "#[derive(Debug, Default, PartialEq, Eq)]", "pub(super) struct Options {");
  ("src/terminal_capabilities.rs", 5, "cfg", "#[cfg(windows)]", "mod ambiguous_width;");
  ("src/terminal_capabilities.rs", 10, "cfg", "#[cfg(unix)]", "mod terminal_identity;");
  ("src/terminal_capabilities.rs", 32, "cfg", "#[cfg(unix)]", "pub(crate) use terminal_identity::requires_inline_screen;");
  ("src/terminal_capabilities.rs", 38, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) fn is_wsl_session() -> bool {");
  ("src/terminal_capabilities.rs", 43, "cfg", "#[cfg(not(target_os = \"linux\"))]", "pub(crate) fn is_wsl_session() -> bool {");
  ("src/terminal_capabilities.rs", 55, "cfg", "#[cfg(target_os = \"linux\")]", "if is_wsl_session()");
  ("src/terminal_capabilities.rs", 72, "cfg", "#[cfg(windows)]", "let identified = identified || {");
  ("src/terminal_capabilities.rs", 183, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) enum FileLinkHost {");
  ("src/terminal_capabilities.rs", 269, "cfg", "#[cfg(unix)]", "pub(crate) enum LivePalette {");
  ("src/terminal_capabilities.rs", 270, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum LivePalette {");
  ("src/terminal_capabilities.rs", 276, "cfg", "#[cfg(unix)]", "pub(crate) fn live_palette() -> Option<LivePalette> {");
  ("src/terminal_capabilities.rs", 288, "cfg", "#[cfg(unix)]", "fn live_palette_for(terminal: &TerminalInfo, term: Option<&str>, ssh: bool) -> Option<LivePalette> {");
  ("src/terminal_capabilities.rs", 304, "cfg", "#[cfg(unix)]", "fn is_herdr_pane(terminal: &TerminalInfo) -> bool {");
  ("src/terminal_capabilities.rs", 313, "cfg", "#[cfg(windows)]", "if !is_ssh_session() {");
  ("src/terminal_capabilities.rs", 320, "cfg", "#[cfg(any(windows, test))]", "fn measured_ambiguous_width(");
  ("src/terminal_capabilities.rs", 347, "cfg", "#[cfg(unix)]", "pub(crate) fn should_probe_inline_screen() -> bool {");
  ("src/terminal_capabilities.rs", 352, "cfg", "#[cfg(unix)]", "pub(crate) fn should_probe_kitty_graphics() -> bool {");
  ("src/terminal_capabilities.rs", 367, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ScrollbackStrategy {");
  ("src/terminal_capabilities.rs", 387, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ClipboardCopyMode {");
  ("src/terminal_capabilities.rs", 519, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum PasteOwner {");
  ("src/terminal_capabilities.rs", 536, "cfg", "#[cfg(target_os = \"linux\")]", "mod primary;");
  ("src/terminal_capabilities.rs", 538, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) use primary::detect_primary_selection;");
  ("src/terminal_capabilities.rs", 541, "cfg", "#[cfg(not(target_os = \"linux\"))]", "pub(crate) fn detect_primary_selection() -> std::sync::Arc<std::sync::atomic::AtomicBool> {");
  ("src/terminal_capabilities.rs", 557, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum WebLinkDisplay {");
  ("src/terminal_capabilities.rs", 597, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) struct TerminalProgramStatusSupport {");
  ("src/terminal_capabilities.rs", 643, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "pub(crate) enum PointerReset {");
  ("src/terminal_hyperlinks/source.rs", 11, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum LineWrapPolicy {");
  ("src/terminal_hyperlinks/source.rs", 13, "default", "#[default]", "Word,");
  ("src/terminal_hyperlinks/source.rs", 24, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct LogicalLineSource {");
  ("src/terminal_hyperlinks.rs", 57, "derive", "#[derive(Clone, Debug, Default, Eq, PartialEq)]", "pub(crate) struct LinkSource {");
  ("src/terminal_hyperlinks.rs", 64, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum LinkOrigin {");
  ("src/terminal_hyperlinks.rs", 66, "default", "#[default]", "Plain,");
  ("src/terminal_hyperlinks.rs", 102, "derive", "#[derive(Clone, Eq)]", "pub(crate) struct TerminalHyperlink {");
  ("src/terminal_hyperlinks.rs", 130, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum DestinationKind {");
  ("src/terminal_hyperlinks.rs", 141, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) enum ReaderLink {");
  ("src/terminal_hyperlinks.rs", 274, "cfg", "#[cfg(windows)]", "for ancestor in path.ancestors().collect::<Vec<_>>().into_iter().rev() {");
  ("src/terminal_hyperlinks.rs", 400, "derive", "#[derive(Clone, Default)]", "pub(crate) struct HyperlinkLine {");
  ("src/terminal_hyperlinks.rs", 1266, "cfg", "#[cfg(windows)]", "fn terminal_links_exclude_devices_and_pipes() {");
  ("src/terminal_hyperlinks.rs", 1274, "cfg", "#[cfg(unix)]", "fn local_file_links_keep_drive_like_posix_directories_distinct() {");
  ("src/terminal_hyperlinks.rs", 1748, "cfg", "#[cfg(unix)]", "{");
  ("src/terminal_palette.rs", 6, "allow", "#[allow(clippy::disallowed_methods)]", "pub fn rgb_color((r, g, b): (u8, u8, u8)) -> Color {");
  ("src/terminal_palette.rs", 11, "allow", "#[allow(clippy::disallowed_methods)]", "pub fn indexed_color(index: u8) -> Color {");
  ("src/terminal_palette.rs", 49, "derive", "#[derive(Debug, Clone, Copy, Eq, PartialEq)]", "pub struct DefaultColors {");
  ("src/terminal_palette.rs", 55, "cfg", "#[cfg(unix)]", "pub(crate) const DEFAULT_COLOR_QUERY: &[u8] = b\"\\x1b]10;?\\x1b\\\\\\x1b]11;?\\x1b\\\\\";");
  ("src/terminal_palette.rs", 59, "cfg", "#[cfg(any(unix, test))]", "pub(crate) struct ColorReplies {");
  ("src/terminal_palette.rs", 60, "derive", "#[derive(Default)]", "pub(crate) struct ColorReplies {");
  ("src/terminal_palette.rs", 66, "cfg", "#[cfg(any(unix, test))]", "impl ColorReplies {");
  ("src/terminal_palette.rs", 84, "cfg", "#[cfg(any(windows, test))]", "impl From<crate::terminal_probe::DefaultColors> for DefaultColors {");
  ("src/terminal_palette.rs", 152, "cfg", "#[cfg(any(unix, windows))]", "pub(crate) fn set_default_colors(colors: Option<DefaultColors>) -> bool {");
  ("src/terminal_palette.rs", 157, "cfg", "#[cfg(any(all(unix, not(test)), windows))]", "mod imp {");
  ("src/terminal_palette.rs", 218, "cfg", "#[cfg(not(any(all(unix, not(test)), windows)))]", "mod imp {");
  ("src/terminal_palette.rs", 226, "cfg", "#[cfg(any(unix, windows))]", "pub(super) fn set_default_colors(_colors: Option<DefaultColors>) -> bool {");
  ("src/terminal_program_status.rs", 35, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum CachedStatus {");
  ("src/terminal_program_status.rs", 84, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ProgramStatus {");
  ("src/terminal_program_status.rs", 93, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ProgramStatusKind {");
  ("src/terminal_program_status.rs", 100, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum StartupDialog {");
  ("src/terminal_program_status.rs", 104, "cfg", "#[cfg(not(debug_assertions))]", "Update,");
  ("src/terminal_program_status.rs", 113, "cfg", "#[cfg(not(debug_assertions))]", "Self::Update => (\"startup/update\", ProgramStatusKind::Question),");
  ("src/terminal_program_status.rs", 121, "derive", "#[derive(Default)]", "pub(crate) struct DialogStatus(Option<StartupDialog>);");
  ("src/terminal_program_status.rs", 275, "derive", "#[derive(Clone, Copy, Debug)]", "struct SetTerminalProgramStatus<'a> {");
  ("src/terminal_program_status.rs", 313, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> io::Result<()> {");
  ("src/terminal_program_status.rs", 320, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/terminal_program_status.rs", 326, "derive", "#[derive(Clone, Copy, Debug)]", "struct ClearTerminalProgramStatus {");
  ("src/terminal_program_status.rs", 344, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> io::Result<()> {");
  ("src/terminal_program_status.rs", 351, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/terminal_size_telemetry.rs", 6, "derive", "#[derive(Clone, Default)]", "pub(crate) struct LaunchTags {");
  ("src/terminal_size_telemetry.rs", 37, "cfg", "#[cfg(unix)]", "let size = crossterm::terminal::window_size().map(|size| Size::new(size.columns, size.rows));");
  ("src/terminal_size_telemetry.rs", 40, "cfg", "#[cfg(not(unix))]", "let size = crossterm::terminal::size().map(|(width, height)| Size::new(width, height));");
  ("src/terminal_title.rs", 38, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum TitleEncoding {");
  ("src/terminal_title.rs", 45, "derive", "#[derive(Debug, Clone, Copy, Eq, PartialEq)]", "pub(crate) enum SetTerminalTitleResult {");
  ("src/terminal_title.rs", 94, "derive", "#[derive(Debug, Clone)]", "struct SetWindowTitle(String);");
  ("src/terminal_title.rs", 105, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> io::Result<()> {");
  ("src/terminal_title.rs", 112, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/text_selection.rs", 12, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum SelectionUnit {");
  ("src/theme_picker.rs", 45, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum PreviewDiffKind {");
  ("src/theme_picker.rs", 52, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "struct PreviewRow {");
  ("src/thread_label.rs", 10, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum ThreadLabelStyle {");
  ("src/thread_label.rs", 12, "default", "#[default]", "Plain,");
  ("src/thread_transcript/activity_pages.rs", 9, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "pub(crate) fn is_hidden_activity_detail(cell: &Arc<dyn HistoryCell>) -> bool {");
  ("src/thread_transcript/activity_pages.rs", 21, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "pub(crate) fn fold_trailing_activity_details(");
  ("src/thread_transcript.rs", 35, "allow", "#[allow( unused_imports, reason = \"Used by later layers of the TUI refresh stack.\" )]", "pub(crate) use computer_groups::join_computer_groups;");
  ("src/thread_transcript.rs", 47, "derive", "#[derive(Debug, Default)]", "pub(crate) struct RecoveryOrder {");
  ("src/thread_transcript.rs", 99, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum RawReasoningVisibility {");
  ("src/token_usage.rs", 11, "derive", "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]", "pub struct TokenUsage {");
  ("src/token_usage.rs", 15, "serde", "#[serde(default)]", "pub cache_write_input_tokens: i64,");
  ("src/token_usage.rs", 71, "derive", "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]", "pub(crate) struct TokenUsageInfo {");
  ("src/tooltips.rs", 79, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/tooltips.rs", 88, "cfg", "#[cfg(not(target_os = \"linux\"))]", "{");
  ("src/tooltips.rs", 208, "derive", "#[derive(Debug, Deserialize)]", "struct AnnouncementTipRaw {");
  ("src/tooltips.rs", 219, "derive", "#[derive(Debug, Deserialize)]", "struct AnnouncementTipDocument {");
  ("src/tooltips.rs", 224, "derive", "#[derive(Debug)]", "struct AnnouncementTip {");
  ("src/tooltips.rs", 235, "derive", "#[derive(Debug, Deserialize, Copy, Clone, PartialEq, Eq)]", "enum TargetOs {");
  ("src/tooltips.rs", 236, "serde", "#[serde(rename_all = \"lowercase\")]", "enum TargetOs {");
  ("src/tooltips.rs", 241, "serde", "#[serde(other)]", "Unknown,");
  ("src/transcript_image/composer.rs", 30, "derive", "#[derive(Clone, Copy, PartialEq)]", "struct TileStyle {");
  ("src/transcript_image/local.rs", 13, "derive", "#[derive(Clone, PartialEq, Eq, Hash)]", "pub(crate) struct ImageFile {");
  ("src/transcript_image/local.rs", 39, "cfg", "#[cfg(unix)]", "{");
  ("src/transcript_image.rs", 71, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum PreviewKind {");
  ("src/transcript_mode.rs", 6, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum TranscriptMode {");
  ("src/transcript_reflow.rs", 26, "derive", "#[derive(Debug, Default)]", "pub(crate) struct TranscriptReflowState {");
  ("src/transcript_view/document.rs", 14, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct DocumentPosition(Position);");
  ("src/transcript_view/document.rs", 18, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) struct DocumentTarget {");
  ("src/transcript_view/follow_control.rs", 13, "derive", "#[derive(Default)]", "pub(super) struct FollowControl {");
  ("src/transcript_view/history_scroll.rs", 16, "derive", "#[derive(PartialEq, Eq)]", "pub(super) enum HistoryScroll {");
  ("src/transcript_view/image_requests.rs", 20, "derive", "#[derive(Clone)]", "pub(super) struct Request {");
  ("src/transcript_view/image_requests.rs", 47, "derive", "#[derive(Default)]", "pub(super) struct TranscriptImages {");
  ("src/transcript_view/input.rs", 53, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum MouseMode<'a> {");
  ("src/transcript_view/input.rs", 60, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum JumpTarget {");
  ("src/transcript_view/layout.rs", 145, "derive", "#[derive(Default)]", "pub(super) struct LayoutCache {");
  ("src/transcript_view/layout.rs", 157, "derive", "#[derive(PartialEq, Eq)]", "struct RenderState {");
  ("src/transcript_view/layout.rs", 176, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) struct CellPresentation {");
  ("src/transcript_view/prompt_header.rs", 11, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) struct SuppressedHeader {");
  ("src/transcript_view/search.rs", 19, "path", "#[path = \"search_footer.rs\"]", "mod footer;");
  ("src/transcript_view/search.rs", 21, "path", "#[path = \"search_presentation.rs\"]", "mod presentation;");
  ("src/transcript_view/search.rs", 28, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum Direction {");
  ("src/transcript_view/search.rs", 34, "derive", "#[derive(Clone, Copy)]", "struct Cursor {");
  ("src/transcript_view/search.rs", 40, "derive", "#[derive(Clone, Copy, Default)]", "enum Progress {");
  ("src/transcript_view/search.rs", 42, "default", "#[default]", "Idle,");
  ("src/transcript_view/search.rs", 51, "derive", "#[derive(Clone)]", "struct Match {");
  ("src/transcript_view/search.rs", 65, "derive", "#[derive(Clone, Copy, Eq, PartialEq)]", "enum SearchMode {");
  ("src/transcript_view/select_mode/blocks.rs", 8, "derive", "#[derive(Clone, Copy)]", "pub(super) struct BlockMark {");
  ("src/transcript_view/select_mode/table.rs", 8, "derive", "#[derive(Clone, Copy)]", "pub(in crate::transcript_view) struct TableMark {");
  ("src/transcript_view/select_mode/table.rs", 15, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(in crate::transcript_view) enum TableMarkKind {");
  ("src/transcript_view/select_mode/table.rs", 21, "derive", "#[derive(Clone, Copy)]", "pub(in crate::transcript_view) struct CellPosition {");
  ("src/transcript_view/select_mode.rs", 26, "derive", "#[derive(Clone, Copy, Default)]", "pub(super) struct SelectMode {");
  ("src/transcript_view/select_mode.rs", 37, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum PendingYank {");
  ("src/transcript_view/select_mode.rs", 43, "derive", "#[derive(Clone, Copy)]", "pub(super) struct Mark {");
  ("src/transcript_view/select_mode.rs", 53, "derive", "#[derive(Clone, Copy)]", "enum Scope {");
  ("src/transcript_view/select_mode.rs", 80, "derive", "#[derive(Clone, Copy)]", "pub(super) struct SelectSearchOrigin {");
  ("src/transcript_view/select_mode.rs", 89, "derive", "#[derive(Clone, Copy)]", "enum CursorMotion {");
  ("src/transcript_view/snapshot.rs", 8, "derive", "#[derive(Clone)]", "pub(super) struct ViewSnapshot {");
  ("src/transcript_view/text.rs", 13, "path", "#[path = \"text_blocks.rs\"]", "pub(super) mod blocks;");
  ("src/transcript_view/text.rs", 15, "path", "#[path = \"text_images.rs\"]", "pub(super) mod images;");
  ("src/transcript_view/text.rs", 17, "path", "#[path = \"text_logical.rs\"]", "mod logical;");
  ("src/transcript_view/text.rs", 20, "path", "#[path = \"text_tabs.rs\"]", "mod tabs;");
  ("src/transcript_view/text.rs", 81, "derive", "#[derive(Clone, Copy, PartialEq)]", "enum DisclosureAnchor {");
  ("src/transcript_view/text.rs", 121, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) struct TableEndpoint {");
  ("src/transcript_view/text_images.rs", 16, "derive", "#[derive(Clone)]", "pub(super) struct InlineImage {");
  ("src/transcript_view/text_logical.rs", 14, "derive", "#[derive(Clone)]", "pub(super) struct LogicalLine {");
  ("src/transcript_view/text_tabs.rs", 24, "derive", "#[derive(Default)]", "pub(super) struct TabStops(Vec<TabStop>);");
  ("src/transcript_view/turn_details.rs", 14, "derive", "#[derive(Clone)]", "pub(crate) enum TurnRow {");
  ("src/transcript_view/turn_details.rs", 109, "derive", "#[derive(Default)]", "pub(super) struct TurnDetails {");
  ("src/transcript_view/turn_details.rs", 130, "derive", "#[derive(Clone, Default)]", "pub(crate) struct ToolGroup {");
  ("src/transcript_view.rs", 70, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "enum EntryKey {");
  ("src/transcript_view.rs", 82, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "struct Anchor {");
  ("src/transcript_view.rs", 92, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "enum Position {");
  ("src/transcript_view.rs", 94, "default", "#[default]", "Latest,");
  ("src/tui/alternate_screen.rs", 15, "cfg", "#[cfg(windows)]", "use crossterm::event::EnableMouseCapture;");
  ("src/tui/alternate_screen.rs", 42, "derive", "#[derive(Default)]", "pub(super) struct AlternateScreen {");
  ("src/tui/alternate_screen.rs", 67, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> Result<()> {");
  ("src/tui/alternate_screen.rs", 72, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/tui/alternate_screen.rs", 174, "cfg", "#[cfg(windows)]", "let result = {");
  ("src/tui/alternate_screen.rs", 185, "cfg", "#[cfg(not(windows))]", "for sequence in [");
  ("src/tui/event_stream.rs", 40, "cfg", "#[cfg(unix)]", "use super::palette_source::PaletteSource;");
  ("src/tui/event_stream.rs", 43, "cfg", "#[cfg(unix)]", "use crate::terminal_capabilities::LivePalette;");
  ("src/tui/event_stream.rs", 62, "cfg", "#[cfg(unix)]", "suspend_handoff_timed_out: AtomicBool,");
  ("src/tui/event_stream.rs", 69, "cfg", "#[cfg(unix)]", "palette: Option<PaletteSource>,");
  ("src/tui/event_stream.rs", 80, "derive", "#[derive(Debug)]", "pub(crate) enum TerminalInput<E = TuiEvent> {");
  ("src/tui/event_stream.rs", 106, "cfg", "#[cfg(unix)]", "if !matches!(self.source, EventBrokerState::Paused)");
  ("src/tui/event_stream.rs", 146, "cfg", "#[cfg(unix)]", "palette: None,");
  ("src/tui/event_stream.rs", 153, "cfg", "#[cfg(unix)]", "suspend_handoff_timed_out: AtomicBool::new(false),");
  ("src/tui/event_stream.rs", 167, "cfg", "#[cfg(unix)]", "if let Some(palette) = &mut state.palette {");
  ("src/tui/event_stream.rs", 182, "cfg", "#[cfg(unix)]", "if let Some(palette) = &mut state.palette {");
  ("src/tui/event_stream.rs", 191, "cfg", "#[cfg(windows)]", ") -> std::io::Result<()> {");
  ("src/tui/event_stream.rs", 194, "cfg", "#[cfg(windows)]", "super::windows_console::prepare_input_handoff(handoff)?;");
  ("src/tui/event_stream.rs", 196, "cfg", "#[cfg(unix)]", "if let Some(palette) = &mut state.palette {");
  ("src/tui/event_stream.rs", 250, "cfg", "#[cfg(windows)]", "impl EventBroker {");
  ("src/tui/event_stream.rs", 264, "cfg", "#[cfg(unix)]", "impl EventBroker {");
  ("src/tui/event_stream.rs", 305, "cfg", "#[cfg(not(windows))]", "events: crossterm::event::EventStream,");
  ("src/tui/event_stream.rs", 307, "cfg", "#[cfg(windows)]", "events: super::windows_key_sequence::WindowsKeySequence<crossterm::event::EventStream>,");
  ("src/tui/event_stream.rs", 315, "cfg", "#[cfg(not(windows))]", "events,");
  ("src/tui/event_stream.rs", 317, "cfg", "#[cfg(windows)]", "events: super::windows_key_sequence::WindowsKeySequence::new(events),");
  ("src/tui/event_stream.rs", 327, "cfg", "#[cfg(windows)]", "let _ = super::windows_console::ensure_input_mode();");
  ("src/tui/event_stream.rs", 334, "cfg", "#[cfg(windows)]", "if result.is_pending() {");
  ("src/tui/event_stream.rs", 371, "cfg", "#[cfg(unix)]", "suspend_context: crate::tui::job_control::SuspendContext,");
  ("src/tui/event_stream.rs", 373, "cfg", "#[cfg(unix)]", "alt_screen_active: Arc<AtomicBool>,");
  ("src/tui/event_stream.rs", 382, "cfg", "#[cfg(unix)]", ") -> Self {");
  ("src/tui/event_stream.rs", 383, "cfg", "#[cfg(unix)]", ") -> Self {");
  ("src/tui/event_stream.rs", 394, "cfg", "#[cfg(unix)]", "suspend_context,");
  ("src/tui/event_stream.rs", 396, "cfg", "#[cfg(unix)]", "alt_screen_active,");
  ("src/tui/event_stream.rs", 632, "cfg", "#[cfg(unix)]", "if crate::tui::job_control::SUSPEND_KEY.is_press(key_event) {");
  ("src/tui/event_stream.rs", 667, "cfg", "#[cfg(unix)]", "if !self.terminal_focused.load(Ordering::Relaxed)");
  ("src/tui/event_stream.rs", 806, "cfg", "#[cfg(unix)]", "crate::tui::job_control::SuspendContext::new(),");
  ("src/tui/event_stream.rs", 808, "cfg", "#[cfg(unix)]", "Arc::new(AtomicBool::new(false)),");
  ("src/tui/frame_rate_limiter.rs", 16, "derive", "#[derive(Debug, Default)]", "pub(super) struct FrameRateLimiter {");
  ("src/tui/frame_requester.rs", 35, "derive", "#[derive(Clone, Debug)]", "pub struct FrameRequester {");
  ("src/tui/input_boundary.rs", 5, "cfg", "#[cfg(unix)]", "use std::io::IsTerminal;");
  ("src/tui/input_boundary.rs", 8, "cfg", "#[cfg(unix)]", "use std::io::stdin;");
  ("src/tui/input_boundary.rs", 32, "cfg", "#[cfg(any(unix, windows))]", "let _ = crossterm::event::discard_buffered_input()?;");
  ("src/tui/input_boundary.rs", 67, "cfg", "#[cfg(unix)]", "let status = if focus_events.is_some() {");
  ("src/tui/input_boundary.rs", 87, "cfg", "#[cfg(windows)]", "let status = crossterm::event::discard_buffered_input()?;");
  ("src/tui/input_boundary.rs", 90, "cfg", "#[cfg(any(unix, windows))]", "if status != crossterm::event::InputDiscardStatus::Complete {");
  ("src/tui/input_boundary.rs", 95, "cfg", "#[cfg(any(unix, windows))]", "match terminal_input_is_readable() {");
  ("src/tui/input_boundary.rs", 108, "cfg", "#[cfg(unix)]", "pub(super) fn terminal_input_is_readable() -> Result<bool> {");
  ("src/tui/input_boundary.rs", 113, "cfg", "#[cfg(unix)]", "fn poll_terminal_input(timeout_ms: libc::c_int) -> Result<bool> {");
  ("src/tui/input_boundary.rs", 146, "cfg", "#[cfg(windows)]", "fn terminal_input_is_readable() -> Result<bool> {");
  ("src/tui/job_control.rs", 41, "derive", "#[derive(Clone)]", "pub struct SuspendContext {");
  ("src/tui/job_control.rs", 43, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) sleep: crate::system_sleep::Control,");
  ("src/tui/job_control.rs", 54, "cfg", "#[cfg(target_os = \"linux\")]", "sleep: crate::system_sleep::Control::default(),");
  ("src/tui/job_control.rs", 91, "cfg", "#[cfg(target_os = \"linux\")]", "self.sleep.prepare_for_job_control_suspend();");
  ("src/tui/job_control.rs", 94, "cfg", "#[cfg(target_os = \"linux\")]", "self.sleep.resume_after_job_control_suspend();");
  ("src/tui/job_control.rs", 184, "derive", "#[derive(Copy, Clone, Debug, Eq, PartialEq)]", "pub(crate) enum ResumeAction {");
  ("src/tui/job_control.rs", 195, "derive", "#[derive(Clone, Debug)]", "pub(crate) enum PreparedResumeAction {");
  ("src/tui/link_pointer.rs", 18, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum PointerShape {");
  ("src/tui/link_pointer.rs", 19, "repr", "#[repr(u8)]", "pub(crate) enum PointerShape {");
  ("src/tui/link_pointer.rs", 21, "default", "#[default]", "Default = 1,");
  ("src/tui/link_pointer.rs", 27, "derive", "#[derive(Default)]", "pub(crate) struct LinkHover {");
  ("src/tui/link_pointer.rs", 61, "derive", "#[derive(Default)]", "pub(super) struct LinkPointer(AtomicU8);");
  ("src/tui/palette_source.rs", 45, "derive", "#[derive(Clone, Copy)]", "enum Phase {");
  ("src/tui/screen_size.rs", 13, "derive", "#[derive(Default)]", "pub(super) struct ScreenSizePolicy {");
  ("src/tui/selection_clipboard.rs", 11, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) struct SelectionCopy {");
  ("src/tui/terminal_stderr.rs", 10, "cfg", "#[cfg(target_os = \"macos\")]", "use std::fs::OpenOptions;");
  ("src/tui/terminal_stderr.rs", 12, "cfg", "#[cfg(target_os = \"macos\")]", "use std::io::IsTerminal;");
  ("src/tui/terminal_stderr.rs", 14, "cfg", "#[cfg(target_os = \"macos\")]", "use std::mem::MaybeUninit;");
  ("src/tui/terminal_stderr.rs", 16, "cfg", "#[cfg(target_os = \"macos\")]", "use std::os::fd::AsRawFd;");
  ("src/tui/terminal_stderr.rs", 18, "cfg", "#[cfg(target_os = \"macos\")]", "use std::os::fd::FromRawFd;");
  ("src/tui/terminal_stderr.rs", 20, "cfg", "#[cfg(target_os = \"macos\")]", "use std::os::fd::OwnedFd;");
  ("src/tui/terminal_stderr.rs", 22, "cfg", "#[cfg(target_os = \"macos\")]", "use std::sync::Mutex;");
  ("src/tui/terminal_stderr.rs", 24, "cfg", "#[cfg(target_os = \"macos\")]", "use std::sync::MutexGuard;");
  ("src/tui/terminal_stderr.rs", 27, "cfg", "#[cfg(target_os = \"macos\")]", "static STDERR_STATE: Mutex<StderrState> = Mutex::new(StderrState {");
  ("src/tui/terminal_stderr.rs", 33, "cfg", "#[cfg(target_os = \"macos\")]", "struct StderrState {");
  ("src/tui/terminal_stderr.rs", 46, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/tui/terminal_stderr.rs", 62, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/tui/terminal_stderr.rs", 74, "cfg", "#[cfg(target_os = \"macos\")]", "fn install_suppression() -> io::Result<Self> {");
  ("src/tui/terminal_stderr.rs", 100, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/tui/terminal_stderr.rs", 113, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/tui/terminal_stderr.rs", 126, "cfg", "#[cfg(target_os = \"macos\")]", "{");
  ("src/tui/terminal_stderr.rs", 138, "cfg", "#[cfg(target_os = \"macos\")]", "fn lock_state() -> io::Result<MutexGuard<'static, StderrState>> {");
  ("src/tui/terminal_stderr.rs", 145, "cfg", "#[cfg(target_os = \"macos\")]", "fn stderr_targets_stdout_terminal() -> bool {");
  ("src/tui/terminal_stderr.rs", 166, "cfg", "#[cfg(target_os = \"macos\")]", "fn suppress_locked(state: &mut StderrState) -> io::Result<()> {");
  ("src/tui/terminal_stderr.rs", 188, "cfg", "#[cfg(target_os = \"macos\")]", "fn restore_locked(state: &mut StderrState) -> io::Result<()> {");
  ("src/tui/terminal_stderr.rs", 255, "serial", "#[serial]", "fn suppresses_stderr_only_while_terminal_is_owned() -> std::io::Result<()> {");
  ("src/tui/terminal_stderr.rs", 285, "serial", "#[serial]", "fn preserves_stderr_when_already_redirected() -> std::io::Result<()> {");
  ("src/tui/windows_console.rs", 2, "cfg", "#[cfg(windows)]", "use crossterm::event::Win32InputMode;");
  ("src/tui/windows_console.rs", 11, "derive", "#[derive(Clone, Copy)]", "pub(super) enum VirtualTerminalInput {");
  ("src/tui/windows_console.rs", 52, "cfg", "#[cfg(windows)]", "static INPUT_SESSION: std::sync::Mutex<InputSession> = std::sync::Mutex::new(InputSession::new());");
  ("src/tui/windows_console.rs", 55, "cfg", "#[cfg(windows)]", "fn input_session() -> std::sync::MutexGuard<'static, InputSession> {");
  ("src/tui/windows_console.rs", 62, "cfg", "#[cfg(windows)]", "fn current_input_mode() -> io::Result<(windows_sys::Win32::Foundation::HANDLE, u32)> {");
  ("src/tui/windows_console.rs", 85, "cfg", "#[cfg(windows)]", "fn set_mode_if_changed(");
  ("src/tui/windows_console.rs", 98, "cfg", "#[cfg(windows)]", "pub(super) fn set_input_record_mode() -> io::Result<()> {");
  ("src/tui/windows_console.rs", 129, "cfg", "#[cfg(windows)]", "pub(super) fn negotiate_framed_paste() {");
  ("src/tui/windows_console.rs", 148, "cfg", "#[cfg(windows)]", "fn enable_framed_paste(reported: Win32InputMode) -> std::io::Result<()> {");
  ("src/tui/windows_console.rs", 160, "cfg", "#[cfg(windows)]", "pub(crate) fn framed_paste_enabled() -> bool {");
  ("src/tui/windows_console.rs", 165, "cfg", "#[cfg(windows)]", "pub(super) fn ensure_input_mode() -> io::Result<()> {");
  ("src/tui/windows_console.rs", 174, "cfg", "#[cfg(windows)]", "pub(super) fn restore_input_mode(handoff: Option<TerminalHandoff>) -> io::Result<()> {");
  ("src/tui/windows_console.rs", 331, "cfg", "#[cfg(windows)]", "pub(super) fn prepare_input_handoff(handoff: super::TerminalHandoff) -> std::io::Result<()> {");
  ("src/tui/windows_key_sequence.rs", 59, "cfg", "#[cfg(windows)]", "pub(super) fn has_buffered_input(&self) -> bool {");
  ("src/tui.rs", 24, "cfg", "#[cfg(not(windows))]", "use crossterm::event::EnableFocusChange;");
  ("src/tui.rs", 61, "cfg", "#[cfg(unix)]", "use crate::tui::job_control::SuspendContext;");
  ("src/tui.rs", 73, "cfg", "#[cfg(unix)]", "mod job_control;");
  ("src/tui.rs", 76, "cfg", "#[cfg(unix)]", "mod palette_source;");
  ("src/tui.rs", 102, "cfg", "#[cfg(any(windows, test))]", "mod windows_console;");
  ("src/tui.rs", 104, "cfg", "#[cfg(windows)]", "pub(crate) use windows_console::framed_paste_enabled;");
  ("src/tui.rs", 106, "cfg", "#[cfg(any(windows, test))]", "mod windows_key_sequence;");
  ("src/tui.rs", 268, "cfg", "#[cfg(windows)]", "windows_console::set_input_record_mode()?;");
  ("src/tui.rs", 278, "cfg", "#[cfg(not(windows))]", "let _ = execute!(stdout(), EnableFocusChange);");
  ("src/tui.rs", 280, "cfg", "#[cfg(windows)]", "let _ = execute!(stdout(), DisableFocusChange);");
  ("src/tui.rs", 285, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct EnableAlternateScroll;");
  ("src/tui.rs", 293, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> Result<()> {");
  ("src/tui.rs", 300, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/tui.rs", 306, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct DisableAlternateScroll;");
  ("src/tui.rs", 314, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> Result<()> {");
  ("src/tui.rs", 321, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/tui.rs", 327, "derive", "#[derive(Clone, Copy)]", "enum RawModeRestore<'a> {");
  ("src/tui.rs", 334, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "enum KeyboardRestore {");
  ("src/tui.rs", 340, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum TerminalHandoff {");
  ("src/tui.rs", 354, "cfg", "#[cfg(unix)]", "let mouse_was_active = ALTERNATE_SCREEN.is_mouse_active();");
  ("src/tui.rs", 376, "cfg", "#[cfg(unix)]", "if let Err(err) = _events.wait_for_exit_reports(mouse_was_active) {");
  ("src/tui.rs", 404, "cfg", "#[cfg(unix)]", "pub fn restore() -> Result<()> {");
  ("src/tui.rs", 419, "cfg", "#[cfg(unix)]", "pub(super) fn reapply_raw_mode_after_resume() -> Result<()> {");
  ("src/tui.rs", 453, "cfg", "#[cfg(windows)]", "if let Err(err) = windows_console::restore_input_mode(/*handoff*/ None) {");
  ("src/tui.rs", 477, "cfg", "#[cfg(unix)]", "fn flush_terminal_input_buffer() {");
  ("src/tui.rs", 489, "cfg", "#[cfg(windows)]", "fn flush_terminal_input_buffer() {");
  ("src/tui.rs", 511, "cfg", "#[cfg(not(any(unix, windows)))]", "pub(crate) fn flush_terminal_input_buffer() {}");
  ("src/tui.rs", 528, "cfg", "#[cfg(windows)]", "windows_console::negotiate_framed_paste();");
  ("src/tui.rs", 531, "cfg", "#[cfg(unix)]", "let backend = CrosstermBackend::new(stdout());");
  ("src/tui.rs", 534, "cfg", "#[cfg(unix)]", "let probe_kitty_graphics = terminal_capabilities::should_probe_kitty_graphics();");
  ("src/tui.rs", 537, "cfg", "#[cfg(unix)]", "let startup_probe = {");
  ("src/tui.rs", 572, "cfg", "#[cfg(unix)]", "ALTERNATE_SCREEN.initial_scroll_enabled.store(");
  ("src/tui.rs", 580, "cfg", "#[cfg(unix)]", "crate::terminal_palette::set_default_colors(startup_probe.default_colors);");
  ("src/tui.rs", 583, "cfg", "#[cfg(unix)]", "let cursor_pos = match startup_probe.cursor_position {");
  ("src/tui.rs", 592, "cfg", "#[cfg(unix)]", "let enhanced_keys_supported = startup_probe");
  ("src/tui.rs", 597, "cfg", "#[cfg(not(unix))]", "let mut backend = CrosstermBackend::new(stdout());");
  ("src/tui.rs", 600, "cfg", "#[cfg(not(unix))]", "let cursor_pos = cursor_position_with_crossterm(&mut backend);");
  ("src/tui.rs", 603, "cfg", "#[cfg(not(unix))]", "let enhanced_keys_supported = keyboard_modes::detect_keyboard_enhancement_supported();");
  ("src/tui.rs", 606, "cfg", "#[cfg(windows)]", "// OSC replies can arrive after their deadline. Defer OSC color queries until directory");
  ("src/tui.rs", 612, "cfg", "#[cfg(unix)]", "let implicit_bidi = startup_probe.implicit_bidi;");
  ("src/tui.rs", 614, "cfg", "#[cfg(not(unix))]", "let implicit_bidi = None;");
  ("src/tui.rs", 623, "cfg", "#[cfg(unix)]", "prefer_inline_screen: startup_probe");
  ("src/tui.rs", 627, "cfg", "#[cfg(not(unix))]", "prefer_inline_screen: false,");
  ("src/tui.rs", 629, "cfg", "#[cfg(unix)]", "probed_kitty_graphics: probe_kitty_graphics.then_some(startup_probe.kitty_graphics),");
  ("src/tui.rs", 631, "cfg", "#[cfg(not(unix))]", "probed_kitty_graphics: None,");
  ("src/tui.rs", 639, "cfg", "#[cfg(not(unix))]", "fn cursor_position_with_crossterm(backend: &mut CrosstermBackend<Stdout>) -> Position {");
  ("src/tui.rs", 647, "cfg", "#[cfg(windows)]", "fn probe_windows_default_colors() {");
  ("src/tui.rs", 677, "derive", "#[derive(Clone, Debug)]", "pub enum TuiEvent {");
  ("src/tui.rs", 704, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum MouseCapture {");
  ("src/tui.rs", 706, "default", "#[default]", "Inherit,");
  ("src/tui.rs", 732, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum DeferredClear {");
  ("src/tui.rs", 755, "cfg", "#[cfg(unix)]", "pub(crate) suspend_context: SuspendContext,");
  ("src/tui.rs", 852, "cfg", "#[cfg(unix)]", "suspend_context: SuspendContext::new(),");
  ("src/tui.rs", 1044, "cfg", "#[cfg(unix)]", "if self.enhanced_keys_supported");
  ("src/tui.rs", 1052, "cfg", "#[cfg(windows)]", "{");
  ("src/tui.rs", 1066, "cfg", "#[cfg(windows)]", "{");
  ("src/tui.rs", 1145, "cfg", "#[cfg(windows)]", "if matches!(_handoff, TerminalHandoff::Picker)");
  ("src/tui.rs", 1153, "cfg", "#[cfg(windows)]", "_handoff,");
  ("src/tui.rs", 1220, "cfg", "#[cfg(windows)]", "if let Err(err) = windows_console::restore_input_mode(Some(handoff)) {");
  ("src/tui.rs", 1247, "cfg", "#[cfg(unix)]", "if let Err(err) = disable_raw_mode() {");
  ("src/tui.rs", 1259, "cfg", "#[cfg(windows)]", "windows_console::negotiate_framed_paste();");
  ("src/tui.rs", 1332, "cfg", "#[cfg(unix)]", "self.suspend_context.clone(),");
  ("src/tui.rs", 1334, "cfg", "#[cfg(unix)]", "self.alt_screen_active.clone(),");
  ("src/tui.rs", 1715, "cfg", "#[cfg(unix)]", "let mut prepared_resume = self");
  ("src/tui.rs", 1735, "cfg", "#[cfg(unix)]", "if let Some(prepared) = prepared_resume.take() {");
  ("src/tui.rs", 1792, "cfg", "#[cfg(unix)]", "{");
  ("src/tui.rs", 1892, "cfg", "#[cfg(unix)]", "let mut prepared_resume = self");
  ("src/tui.rs", 1900, "cfg", "#[cfg(unix)]", "if let Some(prepared) = prepared_resume.take() {");
  ("src/tui.rs", 1934, "cfg", "#[cfg(unix)]", "{");
  ("src/tui.rs", 1977, "cfg", "#[cfg(windows)]", "fn ensure_virtual_terminal_processing() -> Result<()> {");
  ("src/tui.rs", 2020, "cfg", "#[cfg(not(windows))]", "fn ensure_virtual_terminal_processing() -> Result<()> {");
  ("src/turn_end_questions.rs", 21, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct TurnEndQuestion {");
  ("src/turn_end_questions.rs", 32, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct TurnEndOption {");
  ("src/ui_tree/render/allocate.rs", 4, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) struct Item {");
  ("src/ui_tree/render/cache.rs", 15, "derive", "#[derive(Debug)]", "pub(crate) struct PreparedUiTree {");
  ("src/ui_tree/render/constraints.rs", 8, "derive", "#[derive(Clone, Copy)]", "pub(super) struct Constraints<'p> {");
  ("src/ui_tree/render/constraints.rs", 19, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Height {");
  ("src/ui_tree/render/constraints.rs", 50, "derive", "#[derive(Hash, Eq, PartialEq)]", "struct Probe {");
  ("src/ui_tree/render/constraints.rs", 60, "derive", "#[derive(Default)]", "pub(super) struct LayoutPass {");
  ("src/ui_tree/render/flex.rs", 140, "derive", "#[derive(Clone, Copy)]", "struct Shares {");
  ("src/ui_tree/render/output.rs", 14, "derive", "#[derive(Debug, Default)]", "pub(in crate::ui_tree) struct LayoutTree {");
  ("src/ui_tree/render/output.rs", 20, "derive", "#[derive(Debug, Default)]", "struct LineBox {");
  ("src/ui_tree/render/output.rs", 27, "derive", "#[derive(Debug)]", "struct PositionedRun {");
  ("src/ui_tree/render/output.rs", 35, "derive", "#[derive(Debug)]", "enum Content {");
  ("src/ui_tree/render/prepare.rs", 14, "derive", "#[derive(Debug, PartialEq)]", "pub(super) struct RowPaint {");
  ("src/ui_tree/render/prepare.rs", 20, "derive", "#[derive(Debug, PartialEq)]", "pub(super) struct PreparedNode {");
  ("src/ui_tree/render/prepare.rs", 27, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq)]", "pub(super) struct Widths {");
  ("src/ui_tree/render/prepare.rs", 33, "derive", "#[derive(Debug, PartialEq)]", "pub(super) enum NodeKind {");
  ("src/ui_tree/render/prepare.rs", 66, "derive", "#[derive(Default)]", "struct Flow {");
  ("src/ui_tree/render/text.rs", 26, "derive", "#[derive(Clone, Debug, Default, PartialEq)]", "pub(super) struct Paint {");
  ("src/ui_tree/render/text.rs", 56, "derive", "#[derive(Debug, PartialEq)]", "struct Run {");
  ("src/ui_tree/render/text.rs", 64, "derive", "#[derive(Debug)]", "enum RunText {");
  ("src/ui_tree/render/text.rs", 107, "derive", "#[derive(Debug, Default, PartialEq)]", "pub(super) struct Chunk {");
  ("src/ui_tree/render/text.rs", 115, "derive", "#[derive(Debug, Default, PartialEq)]", "enum BreakBefore {");
  ("src/ui_tree/render/text.rs", 117, "default", "#[default]", "Preferred,");
  ("src/ui_tree/render/text.rs", 123, "derive", "#[derive(Debug, Default, PartialEq)]", "pub(super) struct PreparedText {");
  ("src/ui_tree/render/text.rs", 129, "derive", "#[derive(Default)]", "pub(super) struct InlineText {");
  ("src/ui_tree/render/text.rs", 317, "expect", "#[expect(clippy::double_ended_iterator_last)]", "let Some(tail) = run.text.graphemes(true).last() else {");
  ("src/ui_tree/render/text.rs", 637, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Cut {");
  ("src/ui_tree/render/trace.rs", 14, "derive", "#[derive(Default)]", "pub(super) struct Trace {");
  ("src/ui_tree/render.rs", 60, "derive", "#[derive(Clone, Copy)]", "enum Fragment<'a> {");
  ("src/ui_tree/render.rs", 201, "derive", "#[derive(Default)]", "struct Row<'a> {");
  ("src/ui_tree/theme.rs", 186, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq, Serialize, Deserialize)]", "pub(super) enum Color {");
  ("src/ui_tree/theme.rs", 187, "serde", "#[serde(rename_all = \"kebab-case\")]", "pub(super) enum Color {");
  ("src/ui_tree/theme.rs", 201, "serde", "#[serde(untagged)]", "Status(StatusLineAccent),");
  ("src/ui_tree/theme.rs", 203, "serde", "#[serde(untagged)]", "Rgb(HexRgb),");
  ("src/ui_tree/theme.rs", 248, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq, Serialize, Deserialize)]", "test,");
  ("src/ui_tree/theme.rs", 249, "serde", "#[serde(try_from = \"String\", into = \"String\")]", "test,");
  ("src/ui_tree/theme.rs", 278, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq, Serialize, Deserialize)]", "pub(super) enum TextWeight {");
  ("src/ui_tree/theme.rs", 279, "serde", "#[serde(rename_all = \"lowercase\")]", "pub(super) enum TextWeight {");
  ("src/ui_tree.rs", 37, "derive", "#[derive(Clone, Debug, PartialEq, Serialize)]", "pub(crate) struct UiTree(pub(crate) Option<UiNode>);");
  ("src/ui_tree.rs", 41, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "remote = \"Self\",");
  ("src/ui_tree.rs", 42, "serde", "#[serde( remote = \"Self\", tag = \"type\", rename_all = \"kebab-case\", deny_unknown_fields )]", "test,");
  ("src/ui_tree.rs", 55, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "props: TextProps,");
  ("src/ui_tree.rs", 70, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "props: ListProps,");
  ("src/ui_tree.rs", 80, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "children: [(); 0],");
  ("src/ui_tree.rs", 87, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "props: BadgeProps,");
  ("src/ui_tree.rs", 113, "serde", "#[serde(untagged)]", "String(String),");
  ("src/ui_tree.rs", 117, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) struct IconNode {");
  ("src/ui_tree.rs", 119, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct IconNode {");
  ("src/ui_tree.rs", 122, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "children: [(); 0],");
  ("src/ui_tree.rs", 127, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) struct IconProps {");
  ("src/ui_tree.rs", 129, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct IconProps {");
  ("src/ui_tree.rs", 131, "serde", "#[serde(deserialize_with = \"decode::token\")]", "name: IconName,");
  ("src/ui_tree.rs", 134, "serde", "#[serde(default, skip_serializing_if = \"is_default\")]", "inline: bool,");
  ("src/ui_tree.rs", 139, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) enum IconName {");
  ("src/ui_tree.rs", 141, "serde", "#[serde(rename_all = \"kebab-case\")]", "pub(crate) enum IconName {");
  ("src/ui_tree.rs", 161, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) enum BadgeIcon {");
  ("src/ui_tree.rs", 163, "serde", "#[serde(tag = \"type\", rename_all = \"kebab-case\")]", "pub(crate) enum BadgeIcon {");
  ("src/ui_tree.rs", 168, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) enum BadgeChildren {");
  ("src/ui_tree.rs", 170, "serde", "#[serde(untagged)]", "pub(crate) enum BadgeChildren {");
  ("src/ui_tree.rs", 194, "derive", "#[derive(Clone, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "pub(crate) struct ListProps {");
  ("src/ui_tree.rs", 195, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct ListProps {");
  ("src/ui_tree.rs", 198, "serde", "#[serde( default, deserialize_with = \"decode::token\", skip_serializing_if = \"is_default\" )]", "marker: ListMarker,");
  ("src/ui_tree.rs", 207, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "enum ListMarker {");
  ("src/ui_tree.rs", 208, "serde", "#[serde(rename_all = \"lowercase\")]", "enum ListMarker {");
  ("src/ui_tree.rs", 211, "default", "#[default]", "Bullet,");
  ("src/ui_tree.rs", 217, "derive", "#[derive(Clone, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "pub(crate) struct BadgeProps {");
  ("src/ui_tree.rs", 218, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct BadgeProps {");
  ("src/ui_tree.rs", 221, "serde", "#[serde( default, deserialize_with = \"decode::token\", skip_serializing_if = \"is_default\" )]", "color: BadgeColor,");
  ("src/ui_tree.rs", 230, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, Hash, PartialEq, Serialize, Deserialize)]", "enum BadgeColor {");
  ("src/ui_tree.rs", 231, "serde", "#[serde(rename_all = \"lowercase\")]", "enum BadgeColor {");
  ("src/ui_tree.rs", 234, "default", "#[default]", "Secondary,");
  ("src/ui_tree.rs", 243, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) enum BoxProps {");
  ("src/ui_tree.rs", 244, "serde", "#[serde(untagged)]", "pub(crate) enum BoxProps {");
  ("src/ui_tree.rs", 251, "derive", "#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]", "pub(crate) enum DirectedBox {");
  ("src/ui_tree.rs", 252, "serde", "#[serde(tag = \"direction\", rename_all = \"lowercase\")]", "pub(crate) enum DirectedBox {");
  ("src/ui_tree.rs", 259, "derive", "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]", "pub(crate) struct ColProps {");
  ("src/ui_tree.rs", 260, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct ColProps {");
  ("src/ui_tree.rs", 265, "serde", "#[serde(deserialize_with = \"decode::gap\")]", "gap: u64,");
  ("src/ui_tree.rs", 270, "derive", "#[derive(Clone, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "pub(crate) struct TextProps {");
  ("src/ui_tree.rs", 271, "serde", "#[serde(remote = \"Self\", default, deny_unknown_fields)]", "pub(crate) struct TextProps {");
  ("src/ui_tree.rs", 274, "serde", "#[serde( deserialize_with = \"decode::optional_token\", skip_serializing_if = \"Option::is_none\" )]", "color: Option<Color>,");
  ("src/ui_tree.rs", 279, "serde", "#[serde( deserialize_with = \"decode::optional_token\", skip_serializing_if = \"Option::is_none\" )]", "weight: Option<TextWeight>,");
  ("src/ui_tree.rs", 284, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "italic: Option<bool>,");
  ("src/ui_tree.rs", 286, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "underline: Option<bool>,");
  ("src/ui_tree.rs", 289, "serde", "#[serde(rename = \"preserveWhitespace\", skip_serializing_if = \"is_default\")]", "preserve_whitespace: bool,");
  ("src/ui_tree.rs", 293, "serde", "#[serde( rename = \"maxLines\", deserialize_with = \"decode::max_lines\", skip_serializing_if = \"Option::is_none\" )]", "max_lines: Option<u64>,");
  ("src/ui_tree.rs", 302, "derive", "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]", "pub(crate) struct LinkProps {");
  ("src/ui_tree.rs", 303, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct LinkProps {");
  ("src/ui_tree.rs", 307, "serde", "#[serde(default, skip_serializing_if = \"Option::is_none\")]", "pub(crate) title: Option<String>,");
  ("src/ui_tree.rs", 312, "derive", "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]", "test,");
  ("src/ui_tree.rs", 313, "serde", "#[serde(try_from = \"String\")]", "test,");
  ("src/ui_tree.rs", 342, "derive", "#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]", "pub(crate) struct RowProps {");
  ("src/ui_tree.rs", 343, "serde", "#[serde(remote = \"Self\", deny_unknown_fields)]", "pub(crate) struct RowProps {");
  ("src/ui_tree.rs", 348, "serde", "#[serde(deserialize_with = \"decode::gap\")]", "pub(crate) gap: u64,");
  ("src/ui_tree.rs", 352, "serde", "#[serde( default, rename = \"rowGap\", deserialize_with = \"decode::row_gap\", skip_serializing_if = \"Option::is_none\" )]", "pub(crate) row_gap: Option<u64>,");
  ("src/ui_tree.rs", 360, "serde", "#[serde( default, deserialize_with = \"decode::optional_token\", skip_serializing_if = \"Option::is_none\" )]", "background: Option<Color>,");
  ("src/ui_tree.rs", 366, "serde", "#[serde( default, deserialize_with = \"decode::token\", skip_serializing_if = \"is_default\" )]", "wrap: RowWrap,");
  ("src/ui_tree.rs", 375, "serde", "#[serde( default, deserialize_with = \"decode::present_token\", skip_serializing_if = \"Option::is_none\" )]", "justify: Option<RowJustify>,");
  ("src/ui_tree.rs", 384, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "enum RowWrap {");
  ("src/ui_tree.rs", 385, "serde", "#[serde(rename_all = \"lowercase\")]", "enum RowWrap {");
  ("src/ui_tree.rs", 388, "default", "#[default]", "Nowrap,");
  ("src/ui_tree.rs", 393, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]", "enum RowJustify {");
  ("src/ui_tree.rs", 394, "serde", "#[serde(rename_all = \"lowercase\")]", "enum RowJustify {");
  ("src/ui_tree.rs", 397, "default", "#[default]", "Start,");
  ("src/unarchive_prompt.rs", 31, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum UnarchiveChoice {");
  ("src/update_action.rs", 1, "cfg", "#[cfg(any(not(debug_assertions), test))]", "use codex_install_context::InstallContext;");
  ("src/update_action.rs", 3, "cfg", "#[cfg(any(not(debug_assertions), test))]", "use codex_install_context::InstallMethod;");
  ("src/update_action.rs", 5, "cfg", "#[cfg(any(not(debug_assertions), test))]", "use codex_install_context::StandalonePlatform;");
  ("src/update_action.rs", 9, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum UpdateAction {");
  ("src/update_action.rs", 30, "cfg", "#[cfg(any(not(debug_assertions), test))]", "pub(crate) fn from_install_context(context: &InstallContext) -> Option<Self> {");
  ("src/update_action.rs", 82, "cfg", "#[cfg(not(debug_assertions))]", "pub fn get_update_action() -> Option<UpdateAction> {");
  ("src/update_action.rs", 181, "cfg", "#[cfg(unix)]", "fn standalone_unix_update_fails_when_installer_download_fails() {");
  ("src/update_action.rs", 200, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum DaemonUpdateSource {");
  ("src/update_prompt.rs", 4, "cfg", "#![cfg(any(not(debug_assertions), test))]", "use crate::bottom_pane::picker_option_list;");
  ("src/update_prompt.rs", 9, "cfg", "#[cfg(not(debug_assertions))]", "use crate::local_settings::LocalSettings;");
  ("src/update_prompt.rs", 16, "cfg", "#[cfg(not(debug_assertions))]", "use crate::terminal_program_status::StartupDialog;");
  ("src/update_prompt.rs", 19, "cfg", "#[cfg(not(debug_assertions))]", "use crate::tui::Tui;");
  ("src/update_prompt.rs", 21, "cfg", "#[cfg(not(debug_assertions))]", "use crate::tui::TuiEvent;");
  ("src/update_prompt.rs", 24, "cfg", "#[cfg(not(debug_assertions))]", "use crate::updates;");
  ("src/update_prompt.rs", 26, "cfg", "#[cfg(not(debug_assertions))]", "use color_eyre::Result;");
  ("src/update_prompt.rs", 41, "cfg", "#[cfg(not(debug_assertions))]", "use tokio_stream::StreamExt;");
  ("src/update_prompt.rs", 46, "cfg", "#[cfg(not(debug_assertions))]", "pub(crate) enum UpdatePromptOutcome {");
  ("src/update_prompt.rs", 52, "cfg", "#[cfg(not(debug_assertions))]", "pub(crate) async fn run_update_prompt_if_needed(");
  ("src/update_prompt.rs", 112, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum UpdateSelection {");
  ("src/update_prompt.rs", 187, "cfg", "#[cfg(not(debug_assertions))]", "fn latest_version(&self) -> &str {");
  ("src/update_versions.rs", 1, "cfg", "#[cfg(any(not(debug_assertions), test))]", "pub(crate) fn is_newer(latest: &str, current: &str) -> Option<bool> {");
  ("src/update_versions.rs", 9, "cfg", "#[cfg(any(not(debug_assertions), test))]", "pub(crate) fn extract_version_from_latest_tag(latest_tag_name: &str) -> anyhow::Result<String> {");
  ("src/update_versions.rs", 17, "cfg", "#[cfg(any(not(debug_assertions), test))]", "pub(crate) fn is_source_build_version(version: &str) -> bool {");
  ("src/update_versions.rs", 39, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ServerVersionNoticeKind {");
  ("src/update_versions.rs", 63, "cfg", "#[cfg(any(not(debug_assertions), test))]", "fn parse_version(v: &str) -> Option<(u64, u64, u64)> {");
  ("src/updates.rs", 1, "cfg", "#![cfg(not(debug_assertions))]", "use crate::local_settings::LocalSettings;");
  ("src/updates.rs", 67, "derive", "#[derive(Deserialize, Debug, Clone)]", "struct ReleaseInfo {");
  ("src/updates.rs", 72, "derive", "#[derive(Deserialize, Debug, Clone)]", "struct HomebrewCaskInfo {");
  ("src/updates_cache.rs", 8, "derive", "#[derive(Serialize, Deserialize, Debug, Clone)]", "pub(crate) struct VersionInfo {");
  ("src/updates_cache.rs", 13, "serde", "#[serde(default)]", "pub(crate) dismissed_version: Option<String>,");
  ("src/vim_search.rs", 7, "derive", "#[derive(Clone, Copy, Debug, Default)]", "pub(crate) enum SearchDirection {");
  ("src/vim_search.rs", 9, "default", "#[default]", "Forward,");
  ("src/vim_search.rs", 23, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct SearchQuery {");
  ("src/width.rs", 24, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]", "pub(crate) enum AmbiguousWidth {");
  ("src/width.rs", 26, "default", "#[default]", "Narrow,");
  ("src/windows_sandbox.rs", 13, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(crate) struct WindowsSandboxConfig {");
  ("src/windows_sandbox.rs", 21, "cfg_attr", "#[cfg_attr(not(target_os = \"windows\"), allow(dead_code))]", "impl WindowsSandboxConfig {");
  ("src/workspace_command.rs", 40, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct WorkspaceCommand {");
  ("src/workspace_command.rs", 92, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct WorkspaceCommandOutput {");
  ("src/workspace_command.rs", 113, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct WorkspaceCommandError {");
  ("src/workspace_command.rs", 162, "derive", "#[derive(Clone)]", "pub(crate) struct AppServerWorkspaceCommandRunner {");
  ("src/workspace_messages.rs", 7, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum WorkspaceHeadlineFetchResult {");
  ("src/worktree_browser.rs", 13, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct Request {");
  ("src/worktree_browser.rs", 20, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct Entry {");
  ("src/worktree_browser.rs", 27, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct ThreadSummary {");
  ("src/worktree_browser.rs", 34, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum Owner {");
  ("src/worktree_browser.rs", 42, "derive", "#[derive(Clone, Debug)]", "pub(crate) enum Action {");
  ("src/worktree_startup.rs", 12, "derive", "#[derive(Clone, Default)]", "pub(crate) struct WorktreeSourceConfig {");
  ("src/worktree_startup.rs", 47, "derive", "#[derive(Clone)]", "pub(crate) struct ManagedTuiWorktree {");
  ("src/worktree_startup.rs", 165, "allow", "#[allow(clippy::too_many_arguments)]", "pub(super) async fn prepare(");
  ("src/wrapping.rs", 769, "must_use", "#[must_use]", "pub(crate) fn adaptive_wrap_line<'a>(line: &'a Line<'a>, base: RtOptions<'a>) -> Vec<Line<'a>> {");
  ("src/wrapping.rs", 841, "allow", "#[allow(private_bounds)]", "pub(crate) fn adaptive_wrap_lines<'a, I, L>(");
  ("src/wrapping.rs", 870, "derive", "#[derive(Debug, Clone)]", "pub struct RtOptions<'a> {");
  ("src/wrapping.rs", 963, "must_use", "#[must_use]", "pub(crate) fn word_wrap_line<'a, O>(line: &'a Line<'a>, width_or_options: O) -> Vec<Line<'a>>");
  ("src/wrapping.rs", 1118, "derive", "#[derive(Clone, Debug)]", "struct MixedUrlWord {");
  ("src/wrapping.rs", 1350, "derive", "#[derive(Debug)]", "enum LineInput<'a> {");
  ("src/wrapping.rs", 1420, "allow", "#[allow(private_bounds)]", "pub(crate) fn word_wrap_lines<'a, I, O, L>(lines: I, width_or_options: O) -> Vec<Line<'static>>");
  ]

(* The test-harness / test-gate head:
   activation_key_guard.rs .. analytics/plot_tests.rs. *)
let test_gate_entries : entry list =
  [
  ("src/activation_key_guard.rs", 106, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/activation_key_guard.rs", 107, "path", "#[path = \"activation_key_guard_tests.rs\"]", "mod tests;");
  ("src/activation_key_guard_tests.rs", 5, "test", "#[test]", "fn suppresses_activation_until_release_and_bounds_legacy_presses() {");
  ("src/additional_dirs.rs", 46, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/additional_dirs.rs", 60, "test", "#[test]", "fn returns_none_for_workspace_write() {");
  ("src/additional_dirs.rs", 70, "test", "#[test]", "fn returns_none_for_danger_full_access() {");
  ("src/additional_dirs.rs", 80, "test", "#[test]", "fn returns_none_for_external_sandbox() {");
  ("src/additional_dirs.rs", 92, "test", "#[test]", "fn warns_for_read_only() {");
  ("src/additional_dirs.rs", 104, "test", "#[test]", "fn warns_when_profile_can_write_elsewhere_but_not_cwd() {");
  ("src/additional_dirs.rs", 140, "test", "#[test]", "fn returns_none_when_no_additional_dirs() {");
  ("src/analytics/account_layout_tests.rs", 9, "test", "#[test]", "fn account_layouts_show_reports_and_wrap_navigation() {");
  ("src/analytics/account_layout_tests.rs", 51, "tokio::test", "#[tokio::test]", "async fn changing_ranges_and_grouping_preserves_other_reports_and_focus() {");
  ("src/analytics/account_layout_tests.rs", 118, "tokio::test", "#[tokio::test]", "async fn business_tokens_filter_models() {");
  ("src/analytics/account_layout_tests.rs", 160, "tokio::test", "#[tokio::test]", "async fn account_pending_and_error_do_not_start_reports() {");
  ("src/analytics/account_layout_tests.rs", 184, "tokio::test", "#[tokio::test]", "async fn account_reports_request_only_eligible_endpoints_and_refresh() {");
  ("src/analytics/account_layout_tests.rs", 267, "tokio::test", "#[tokio::test]", "async fn grouping_cycle_uses_current_server_capabilities() {");
  ("src/analytics/account_layout_tests.rs", 286, "test", "#[test]", "fn ungrouped_sections_preserve_configured_g_jump_top() {");
  ("src/analytics/account_layout_tests.rs", 307, "test", "#[test]", "fn business_chats_display_only_supplied_dollars() {");
  ("src/analytics/account_layout_tests.rs", 333, "tokio::test", "#[tokio::test]", "async fn unsupported_workspace_plans_hide_top_chats_and_skip_loading() {");
  ("src/analytics/account_layout_tests.rs", 345, "tokio::test", "#[tokio::test]", "async fn education_plans_hide_top_chats_and_skip_loading() {");
  ("src/analytics/account_layout_tests.rs", 373, "tokio::test", "#[tokio::test]", "async fn supported_workspace_plans_enable_top_chats() {");
  ("src/analytics/account_layout_tests.rs", 389, "tokio::test", "#[tokio::test]", "async fn unknown_plan_keeps_summary_available_without_billing_reports() {");
  ("src/analytics/account_layout_tests.rs", 426, "test", "#[test]", "fn navigation_keeps_its_row_when_sections_change() {");
  ("src/analytics/account_layout_tests.rs", 451, "test", "#[test]", "fn taller_report_reveals_more_legend_rows_and_keeps_timestamp_in_controls() {");
  ("src/analytics/account_plan_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn refresh_uses_server_plan_and_routes_with_unchanged_credentials() {");
  ("src/analytics/account_plan_tests.rs", 60, "tokio::test", "#[tokio::test]", "async fn failed_plan_discovery_can_retry_without_using_token_plan() {");
  ("src/analytics/activity_chart/palette.rs", 149, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/activity_chart/palette.rs", 150, "path", "#[path = \"palette_tests.rs\"]", "mod tests;");
  ("src/analytics/activity_chart/palette_tests.rs", 6, "test", "#[test]", "fn current_palette_uses_effective_terminal_color_level() {");
  ("src/analytics/activity_chart/palette_tests.rs", 34, "test", "#[test]", "fn truecolor_palette_blends_theme_accent_against_dark_background() {");
  ("src/analytics/activity_chart/palette_tests.rs", 65, "test", "#[test]", "fn truecolor_palette_blends_empty_cell_for_light_background() {");
  ("src/analytics/activity_chart/palette_tests.rs", 88, "test", "#[test]", "fn ansi16_palette_uses_theme_accent_without_green_fallback() {");
  ("src/analytics/activity_chart/palette_tests.rs", 106, "test", "#[test]", "fn non_rgb_theme_accent_remains_active_fallback() {");
  ("src/analytics/activity_chart/palette_tests.rs", 128, "test", "#[test]", "fn missing_terminal_colors_use_theme_accent_fallback() {");
  ("src/analytics/activity_chart.rs", 317, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/activity_chart.rs", 318, "path", "#[path = \"activity_chart_tests.rs\"]", "mod tests;");
  ("src/analytics/activity_chart_tests.rs", 14, "test", "#[test]", "fn duplicate_dates_sum_and_negative_values_clamp() {");
  ("src/analytics/activity_chart_tests.rs", 38, "test", "#[test]", "fn bar_levels_fill_from_bottom() {");
  ("src/analytics/activity_chart_tests.rs", 46, "test", "#[test]", "fn token_activity_view_aliases_parse() {");
  ("src/analytics/activity_chart_tests.rs", 64, "test", "#[test]", "fn daily_graph_snapshot_uses_distinct_empty_and_active_cells() {");
  ("src/analytics/activity_chart_tests.rs", 99, "test", "#[test]", "fn daily_graph_snapshot_stays_left_aligned_in_wide_terminal() {");
  ("src/analytics/activity_chart_tests.rs", 120, "test", "#[test]", "fn weekly_graph_snapshot_renders_bar_chart_and_caption() {");
  ("src/analytics/activity_chart_tests.rs", 164, "test", "#[test]", "fn cumulative_graph_snapshot_renders_running_total_bar_chart_and_caption() {");
  ("src/analytics/activity_chart_tests.rs", 208, "test", "#[test]", "fn year_window_ignores_other_dates_and_saturates_extreme_totals() {");
  ("src/analytics/chat_panel_tests.rs", 6, "test", "#[test]", "fn chats_range_controls_and_visible_rows() {");
  ("src/analytics/chat_panel_tests.rs", 54, "test", "#[test]", "fn chats_breakdown_ranks_nonzero_groups_and_reflows() {");
  ("src/analytics/chat_panel_tests.rs", 108, "test", "#[test]", "fn chats_long_title_keeps_detail_indent_and_counts_missing_estimates() {");
  ("src/analytics/chat_panel_tests.rs", 123, "tokio::test", "#[tokio::test]", "async fn unavailable_chats_do_not_open_invisible_details() {");
  ("src/analytics/chat_panel_tests.rs", 149, "test", "#[test]", "fn unavailable_chat_titles_are_hidden_in_panel_and_overview() {");
  ("src/analytics/chat_panel_tests.rs", 166, "test", "#[test]", "fn moving_chat_selection_collapses_details_before_they_leave_the_viewport() {");
  ("src/analytics/chat_panel_tests.rs", 186, "test", "#[test]", "fn chat_help_and_zero_credit_action_follow_account_and_detail_state() {");
  ("src/analytics/chats.rs", 216, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/chats.rs", 217, "path", "#[path = \"chats_tests.rs\"]", "mod tests;");
  ("src/analytics/chats_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn incomplete_chat_batches_retain_available_estimates_without_inventing_zeroes() {");
  ("src/analytics/chats_tests.rs", 45, "tokio::test", "#[tokio::test]", "async fn indexed_chat_listing_restarts_on_database_error_and_keeps_estimate_budget() {");
  ("src/analytics/chats_tests.rs", 187, "tokio::test", "#[tokio::test]", "async fn unavailable_chat_batches_bound_requests_during_an_outage() {");
  ("src/analytics/client.rs", 22, "cfg", "#[cfg(test)]", "use std::sync::Arc;");
  ("src/analytics/client.rs", 394, "cfg", "#[cfg(test)]", "pub(super) mod tests;");
  ("src/analytics/client.rs", 395, "path", "#[path = \"client_tests.rs\"]", "pub(super) mod tests;");
  ("src/analytics/client.rs", 398, "cfg", "#[cfg(test)]", "pub(super) mod connection_tests;");
  ("src/analytics/client.rs", 399, "path", "#[path = \"connection_tests.rs\"]", "pub(super) mod connection_tests;");
  ("src/analytics/client.rs", 402, "cfg", "#[cfg(test)]", "mod account_plan_tests;");
  ("src/analytics/client.rs", 403, "path", "#[path = \"account_plan_tests.rs\"]", "mod account_plan_tests;");
  ("src/analytics/client_tests.rs", 36, "tokio::test", "#[tokio::test]", "async fn analytics_rejects_account_and_user_changes_before_requests() {");
  ("src/analytics/client_tests.rs", 53, "tokio::test", "#[tokio::test]", "async fn analytics_uses_current_server_credentials_and_retries_once_on_unauthorized() {");
  ("src/analytics/client_tests.rs", 85, "tokio::test", "#[tokio::test]", "async fn analytics_retries_session_initialization_after_sign_in() {");
  ("src/analytics/client_tests.rs", 103, "tokio::test", "#[tokio::test]", "async fn analytics_matches_app_account_routes_and_parameters() {");
  ("src/analytics/client_tests.rs", 296, "tokio::test", "#[tokio::test]", "async fn analytics_uses_api_response_for_usage_and_turns_availability() {");
  ("src/analytics/client_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn analytics_reuses_payload_for_grouping_and_rejects_account_changes() {");
  ("src/analytics/client_tests.rs", 371, "tokio::test", "#[tokio::test]", "async fn token_model_filter_reuses_the_account_scoped_response() {");
  ("src/analytics/client_tests.rs", 421, "tokio::test", "#[tokio::test]", "async fn legacy_usage_falls_back_to_surface_for_attribution_only_groupings() {");
  ("src/analytics/client_tests.rs", 449, "tokio::test", "#[tokio::test]", "async fn invalid_ranges_fail_without_requesting_reports() {");
  ("src/analytics/client_tests.rs", 464, "tokio::test", "#[tokio::test]", "async fn unknown_plan_exposes_no_credit_breakdowns() {");
  ("src/analytics/client_tests.rs", 478, "tokio::test", "#[tokio::test]", "async fn in_flight_account_switch_retains_refresh_guidance() {");
  ("src/analytics/client_tests.rs", 500, "tokio::test", "#[tokio::test]", "async fn missing_breakdowns_remain_unavailable() {");
  ("src/analytics/client_tests.rs", 522, "tokio::test", "#[tokio::test]", "async fn out_of_range_legacy_rows_do_not_disable_attribution() {");
  ("src/analytics/client_tests.rs", 557, "tokio::test", "#[tokio::test]", "async fn invalid_reports_can_retry_without_recreating_the_session() {");
  ("src/analytics/client_tests.rs", 591, "tokio::test", "#[tokio::test]", "async fn invalid_cached_breakdowns_are_evicted_before_retry() {");
  ("src/analytics/client_tests.rs", 650, "tokio::test", "#[tokio::test]", "async fn live_account_identity_is_visible_and_closing_aborts_pending_loads() {");
  ("src/analytics/client_tests.rs", 681, "tokio::test", "#[tokio::test]", "async fn plan_history_rejects_account_change_during_response() {");
  ("src/analytics/client_tests.rs", 708, "path", "#[path = \"profile_identity_tests.rs\"]", "mod profile_identity;");
  ("src/analytics/compact_tests.rs", 4, "test", "#[test]", "fn report_headlines_and_axes_compact_large_values() {");
  ("src/analytics/connection_tests.rs", 122, "tokio::test", "#[tokio::test]", "async fn connected_reports_share_an_account_and_recover_profile_errors() {");
  ("src/analytics/connection_tests.rs", 215, "tokio::test", "#[tokio::test]", "async fn account_lookup_failure_recovers_on_refresh_with_the_server_plan() {");
  ("src/analytics/consumer_refresh_tests.rs", 8, "test", "#[test]", "fn consumer_chats_keep_missing_rows_and_only_offer_known_metrics() {");
  ("src/analytics/consumer_refresh_tests.rs", 108, "test", "#[test]", "fn consumer_chats_show_all_rows_and_collapse_details_before_closing() {");
  ("src/analytics/dashboard_tests.rs", 8, "test", "#[test]", "fn dashboard_focus_uses_marker_and_default_foreground_title() {");
  ("src/analytics/dashboard_tests.rs", 32, "test", "#[test]", "fn dashboard_cards_align_and_keep_stable_summary_heights() {");
  ("src/analytics/dashboard_tests.rs", 80, "test", "#[test]", "fn overview_closes_on_escape_with_retained_day_details() {");
  ("src/analytics/data.rs", 208, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/data.rs", 209, "path", "#[path = \"data_tests.rs\"]", "mod tests;");
  ("src/analytics/data_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn completed_loads_publish_data_unavailability_and_errors() {");
  ("src/analytics/data_tests.rs", 26, "tokio::test", "#[tokio::test]", "async fn replacing_a_pending_load_cancels_its_request() {");
  ("src/analytics/data_tests.rs", 41, "tokio::test", "#[tokio::test]", "async fn panicking_loads_request_a_frame_and_report_interruption() {");
  ("src/analytics/data_tests.rs", 61, "test", "#[test]", "fn rpc_errors_do_not_expose_server_diagnostics() {");
  ("src/analytics/data_tests.rs", 77, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn extended_chat_load_budget_still_times_out_and_can_be_cancelled() {");
  ("src/analytics/data_tests.rs", 98, "test", "#[test]", "fn compact_counts_round_promote_units_and_preserve_small_adjustments() {");
  ("src/analytics/mouse_tests.rs", 23, "tokio::test", "#[tokio::test]", "async fn mouse_routing_keeps_clipped_tabs_and_refresh_targets_account_scoped() {");
  ("src/analytics/mouse_tests.rs", 68, "test", "#[test]", "fn clipped_controls_ignore_remapped_keys_and_obsolete_frames() {");
  ("src/analytics/mouse_tests.rs", 148, "test", "#[test]", "fn wheel_scrolls_only_the_painted_body_within_its_bounds() {");
  ("src/analytics/navigation_tests.rs", 22, "test", "#[test]", "fn vim_chart_navigation_matches_arrows_in_focused_and_dashboard_views() {");
  ("src/analytics/navigation_tests.rs", 63, "test", "#[test]", "fn vim_plan_navigation_preserves_independent_windows_and_collapses_old_details() {");
  ("src/analytics/navigation_tests.rs", 121, "test", "#[test]", "fn vim_summary_navigation_scrolls_like_arrows() {");
  ("src/analytics/navigation_tests.rs", 153, "test", "#[test]", "fn vim_chat_navigation_expands_collapses_and_moves_like_arrows() {");
  ("src/analytics/navigation_tests.rs", 202, "test", "#[test]", "fn configured_dashboard_accept_precedes_report_shortcuts() {");
  ("src/analytics/navigation_tests.rs", 235, "test", "#[test]", "fn configured_question_mark_keeps_its_action_and_hides_help_hint() {");
  ("src/analytics/navigation_tests.rs", 259, "test", "#[test]", "fn configured_vim_keys_win_over_horizontal_aliases() {");
  ("src/analytics/navigation_tests.rs", 275, "test", "#[test]", "fn vim_aliases_respect_removed_and_remapped_arrows() {");
  ("src/analytics/navigation_tests.rs", 299, "test", "#[test]", "fn horizontal_aliases_ignore_modifiers_and_release_but_accept_repeat() {");
  ("src/analytics/normalize.rs", 362, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/normalize.rs", 363, "path", "#[path = \"normalize_tests.rs\"]", "mod tests;");
  ("src/analytics/normalize_tests.rs", 7, "test", "#[test]", "fn turn_start_includes_all_features_and_missing_attribution_is_unavailable() {");
  ("src/analytics/normalize_tests.rs", 45, "test", "#[test]", "fn signed_credits_keep_daily_activity_when_the_period_nets_to_zero() {");
  ("src/analytics/normalize_tests.rs", 78, "test", "#[test]", "fn message_surfaces_include_both_desktop_clients_and_unmapped_counts() {");
  ("src/analytics/normalize_tests.rs", 113, "test", "#[test]", "fn enterprise_credit_series_keep_labels_signed_values_and_freshness() {");
  ("src/analytics/normalize_tests.rs", 146, "test", "#[test]", "fn credit_timestamps_and_legacy_model_usage_follow_app_fallbacks() {");
  ("src/analytics/normalize_tests.rs", 167, "test", "#[test]", "fn count_reports_preserve_explicit_zero_and_omit_unreported_days() {");
  ("src/analytics/normalize_tests.rs", 199, "test", "#[test]", "fn legacy_consumer_history_keeps_daily_products_and_models() {");
  ("src/analytics/normalize_tests.rs", 252, "test", "#[test]", "fn complete_attribution_wins_consistently_and_incomplete_attribution_is_not_mixed() {");
  ("src/analytics/normalize_tests.rs", 298, "test", "#[test]", "fn duplicate_message_dates_preserve_each_records_other_remainder() {");
  ("src/analytics/normalize_tests.rs", 337, "test", "#[test]", "fn unsupported_message_groupings_fail_even_without_records() {");
  ("src/analytics/plan.rs", 117, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/plan.rs", 118, "path", "#[path = \"plan_tests.rs\"]", "mod tests;");
  ("src/analytics/plan_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn resize_keeps_visible_weekly_selection_and_respects_manual_scroll() {");
  ("src/analytics/plan_tests.rs", 118, "test", "#[test]", "fn period_navigation_preserves_unknowns_and_resets_on_new_snapshot() {");
  ("src/analytics/plan_tests.rs", 153, "test", "#[test]", "fn unavailable_empty_and_zero_history_are_distinct() {");
  ("src/analytics/plan_tests.rs", 212, "tokio::test", "#[tokio::test]", "async fn unavailable_consumer_plan_does_not_block_other_reports() {");
  ("src/analytics/plan_tests.rs", 245, "test", "#[test]", "fn plan_escape_collapses_details_before_closing() {");
  ("src/analytics/plan_tests.rs", 258, "test", "#[test]", "fn moving_period_selection_collapses_its_previous_details() {");
  ("src/analytics/plan_tests.rs", 298, "test", "#[test]", "fn invalid_history_returns_safe_errors() {");
  ("src/analytics/plan_tests.rs", 314, "test", "#[test]", "fn plan_clocks_follow_preference_and_keep_utc() {");
  ("src/analytics/plot.rs", 174, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/plot.rs", 175, "path", "#[path = \"plot_tests.rs\"]", "mod tests;");
  ("src/analytics/plot_tests.rs", 61, "test", "#[test]", "fn numeric_axes_use_readable_intervals() {");
  ("src/analytics/plot_tests.rs", 87, "test", "#[test]", "fn stacked_parts_keep_the_remainder_and_full_denominator() {");
  ("src/analytics/plot_tests.rs", 113, "test", "#[test]", "fn signed_chart_on_light_terminal() {");
  ("src/analytics/plot_tests.rs", 124, "test", "#[test]", "fn signed_chart_on_dark_terminal() {");
  ("src/analytics/plot_tests.rs", 177, "test", "#[test]", "fn missing_zero_and_narrow_charts_keep_the_selection_visible() {");
  ("src/analytics/plot_tests.rs", 242, "test", "#[test]", "fn zero_credit_history_uses_a_readable_scale() {");
  ("src/analytics/plot_tests.rs", 270, "test", "#[test]", "fn partial_cells_use_the_midpoint_and_descend_from_the_baseline() {");
  ("src/analytics/plot_tests.rs", 312, "test", "#[test]", "fn oversized_axes_are_hidden_instead_of_truncated() {");
  ("src/analytics/plot_tests.rs", 347, "test", "#[test]", "fn selected_callout_keeps_the_authoritative_daily_total() {");
  ("src/analytics/plot_tests.rs", 368, "test", "#[test]", "fn narrow_long_range_charts_never_truncate_dates() {");
  ("src/analytics/plot_tests.rs", 400, "test", "#[test]", "fn tiny_segments_keep_their_series_color_beside_a_large_day() {");
  ]

let embodied_entries = production_entries @ test_gate_entries

(* ---- attribute effect semantics for this chunk ---- *)

let count_head_in entries head =
  List.length (List.filter (fun (_, _, h, _, _) -> h = head) entries)

let count_head head = count_head_in embodied_entries head

let embodied_default_variants =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "default"
      then Some (A.default_variant_name target)
      else None)
    embodied_entries

(* #[path = ".."] module redirects, in source order: the
   production redirects first, then the test-module
   redirects of the test-gate head. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* The single cfg_attr gate in this chunk applies
   allow(dead_code) off Windows to the sandbox config
   impl (the Windows build is its only caller). *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

(* #[serial] test fns: the two terminal-stderr tests
   serial_test runs one at a time because they redirect
   the process stderr fd. *)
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

(* serde rename pairs (field -> wire name), in source
   order, and the directive census over the split
   directive lists.  This chunk carries the ui_tree
   remote-derive serde surface (remote = "Self" with
   deny_unknown_fields, untagged node unions, tag =
   "type" / "direction"). *)
let serde_rename_pairs =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "serde" then None
      else
        match B.directive_values attr "rename" with
        | name :: _ -> Some (B.field_name target, name)
        | [] -> None)
    embodied_entries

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
                   (fun d -> C.serde_directive_name d = name)
                   ds)
        | _ -> acc)
    0 embodied_entries

let repr_directives =
  List.concat_map
    (fun (_, _, head, attr, _) ->
      if head <> "repr" then []
      else
        match A.classify attr with
        | A.Repr_directives ds -> ds
        | _ -> [])
    embodied_entries

let debug_formats =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "debug" then None
      else
        match A.classify attr with
        | A.Debug_format fmt -> Some fmt
        | _ -> None)
    embodied_entries

(* Bare #[must_use] on the two wrapping entry points:
   discarding the wrapped lines is always a bug. *)
let must_use_count =
  List.length
    (List.filter
       (fun (_, _, head, attr, _) ->
         head = "must_use"
         && (match A.classify attr with
             | A.Must_use None -> true
             | _ -> false))
       embodied_entries)

let allow_lints =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "allow" then None
      else
        match A.classify attr with
        | A.Allow_lint lint -> Some lint
        | _ -> None)
    embodied_entries

let expect_lints =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "expect" then None
      else
        match A.classify attr with
        | A.Expect_lint lint -> Some lint
        | _ -> None)
    embodied_entries

(* Inline hints: all eight are plain #[inline] on the
   table_detect line classifiers; no #[inline(never)]
   remains in the residual after this chunk. *)
let count_inline_hint hint =
  List.length
    (List.filter
       (fun (_, _, head, attr, _) ->
         head = "inline"
         && (match A.classify attr with
             | A.Inline_hint value -> value = hint
             | _ -> false))
       embodied_entries)

(* Test-harness head: #[test] versus #[tokio::test], the
   tokio runtime arguments, and the harness fn names in
   source order.  The cfg gates of the head are all
   cfg(test) test-module gates. *)
let harness_kinds =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "test" && head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (kind, _) -> Some kind
        | _ -> None)
    embodied_entries

let tokio_runtime_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (_, args) -> args
        | _ -> None)
    embodied_entries

let harness_fn_name target =
  let target = A.trim target in
  let target =
    if A.starts_with "async fn " target then
      String.sub target 9 (String.length target - 9)
    else if A.starts_with "fn " target then
      String.sub target 3 (String.length target - 3)
    else target
  in
  match String.index_opt target '(' with
  | Some i -> String.sub target 0 i
  | None -> target

let harness_fn_names =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "test" || head = "tokio::test"
      then Some (harness_fn_name target)
      else None)
    embodied_entries

let test_gate_cfg_exprs =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg" then None
      else
        match A.classify attr with
        | A.Cfg_gate expr -> Some expr
        | _ -> None)
    test_gate_entries

let attribute_system_sleep_wrapping_pin =
  List.length production_entries = 556
  && List.length test_gate_entries = 144
  && List.length embodied_entries = 700
  && count_head "cfg" = 264 && count_head "derive" = 207 && count_head "test" = 78 && count_head "serde" = 51 && count_head "tokio::test" = 41 && count_head "path" = 20 && count_head "default" = 15 && count_head "inline" = 8 && count_head "allow" = 8 && count_head "serial" = 2 && count_head "must_use" = 2 && count_head "debug" = 1 && count_head "repr" = 1 && count_head "expect" = 1 && count_head "cfg_attr" = 1
  && count_head_in production_entries "test" = 0
  && count_head_in production_entries "tokio::test" = 0
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && A.classify "#[test]" = A.Test_harness ("test", None)
  && A.classify "#[tokio::test(start_paused = true)]"
     = A.Test_harness
         ("tokio::test", Some "start_paused = true")
  && A.classify "#[repr(u8)]" = A.Repr_directives [ "u8" ]
  && embodied_default_variants = [ "Enabled"; "Word"; "Plain"; "Plain"; "Idle"; "Latest"; "Default = 1"; "Inherit"; "Preferred"; "Bullet"; "Secondary"; "Nowrap"; "Start"; "Forward"; "Narrow" ]
  && path_redirects = [ "terminal_probe/windows_replay.rs"; "terminal_probe/windows.rs"; "search_footer.rs"; "search_presentation.rs"; "text_blocks.rs"; "text_images.rs"; "text_logical.rs"; "text_tabs.rs"; "activation_key_guard_tests.rs"; "palette_tests.rs"; "activity_chart_tests.rs"; "chats_tests.rs"; "client_tests.rs"; "connection_tests.rs"; "account_plan_tests.rs"; "profile_identity_tests.rs"; "data_tests.rs"; "normalize_tests.rs"; "plan_tests.rs"; "plot_tests.rs" ]
  && cfg_attr_gates
     = [ ("not(target_os = \"windows\")", "allow(dead_code)") ]
  && serial_test_fns = [ "suppresses_stderr_only_while_terminal_is_owned"; "preserves_stderr_when_already_redirected" ]
  && serde_rename_pairs = [ ("preserve_whitespace", "preserveWhitespace"); ("max_lines", "maxLines"); ("row_gap", "rowGap") ]
  && count_serde_directive "default" = 16
  && count_serde_directive "skip_serializing_if" = 19
  && count_serde_directive "deny_unknown_fields" = 9
  && count_serde_directive "rename_all" = 11
  && count_serde_directive "remote" = 9
  && count_serde_directive "deserialize_with" = 12
  && count_serde_directive "untagged" = 5
  && count_serde_directive "tag" = 3
  && count_serde_directive "rename" = 3
  && count_serde_directive "try_from" = 2
  && count_serde_directive "into" = 1
  && count_serde_directive "other" = 1
  && repr_directives = [ "u8" ]
  && debug_formats = [ "TaskMention({label_style:?})" ]
  && must_use_count = 2
  && allow_lints = [ "clippy::disallowed_methods"; "clippy::disallowed_methods"; "dead_code, reason = \"Used by later layers of the TUI refresh stack.\""; "dead_code, reason = \"Used by later layers of the TUI refresh stack.\""; "unused_imports, reason = \"Used by later layers of the TUI refresh stack.\""; "clippy::too_many_arguments"; "private_bounds"; "private_bounds" ]
  && expect_lints = [ "clippy::double_ended_iterator_last" ]
  && count_inline_hint None = 8
  && count_inline_hint (Some "never") = 0
  && List.length harness_kinds = 119
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 78
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 41
  && tokio_runtime_args = [ "start_paused = true" ]
  && List.length harness_fn_names = 119
  && List.hd harness_fn_names
     = "suppresses_activation_until_release_and_bounds_legacy_presses"
  && List.nth harness_fn_names 118
     = "tiny_segments_keep_their_series_color_beside_a_large_day"
  && test_gate_cfg_exprs
     = [ "test"; "test"; "test"; "test"; "test"; "test";
         "test"; "test"; "test"; "test"; "test"; "test";
         "test" ]
  (* Production deviation fixed this round: wrapping.rs
     is_decorative_marker_token trims with Rust str::trim
     (Unicode White_Space), so an NBSP-padded bullet is a
     decorative marker, not substantive text. *)
  && not
       (Codex_wrapping_url_surface.is_substantive_non_url_token
          "\194\160-\194\160")
  && Codex_wrapping_url_surface.is_substantive_non_url_token
       "word"
