(* Attribute semantics surface: fourth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-two).  Upstream codex-rs/tui at 52baeae:
   the next 700 production-semantic attribute occurrences
   in path order after round forty-one's
   history_cell/patches.rs PendingGeneratedImages derive
   (history_cell/plans.rs StreamingPlanTailCell derive ..
   system_sleep.rs macos cfg), where production-semantic
   means a non-test file, a non-test-harness head, and not
   a pure test gate (cfg(test) / cfg(all(test, ..)) /
   cfg_attr(test, ..) / path to a *_tests.rs, tests.rs or
   *_test_support.rs file, inner #![cfg(test)] included).
   Each entry carries source, line, head, full attribute
   text (whitespace-collapsed) and target line, moved
   verbatim out of the codex_attribute_residual_*
   registry.  The effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect; this
   chunk is the first to embody the crate-root inner
   attributes (recursion_limit 256 and the clippy deny
   lints in lib.rs/main.rs), repr(u8)/repr(C), the macOS
   framework link directives, and the slash-command strum
   ids, on top of cfg gating, derive trait sets, serde
   directives, path redirects, default variants, error
   formats, inline hints, serial tests and lint
   allow/expect.  It also exhausts the residual error,
   strum, clap, from, deny, link and recursion_limit
   heads.  ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface
module B = Codex_attribute_app_event_to_cli_surface
module C = Codex_attribute_cli_to_history_cell_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/history_cell/plans.rs", 41, "derive", "#[derive(Debug, Eq)]", "pub(crate) struct StreamingPlanTailCell {");
  ("src/history_cell/plans.rs", 125, "derive", "#[derive(Debug)]", "pub(crate) struct ProposedPlanCell {");
  ("src/history_cell/plans.rs", 138, "derive", "#[derive(Debug)]", "pub(crate) struct ProposedPlanStreamCell {");
  ("src/history_cell/plans.rs", 234, "derive", "#[derive(Debug)]", "pub(crate) struct PlanUpdateCell {");
  ("src/history_cell/request_user_input.rs", 7, "derive", "#[derive(Debug)]", "pub(crate) struct RequestUserInputResultCell {");
  ("src/history_cell/search.rs", 39, "derive", "#[derive(Debug)]", "pub(crate) struct WebSearchCell {");
  ("src/history_cell/separators.rs", 13, "derive", "#[derive(Debug, PartialEq, Eq, PartialOrd, Ord)]", "pub(crate) enum CompletionBoundary {");
  ("src/history_cell/separators.rs", 28, "derive", "#[derive(Debug)]", "pub struct FinalMessageSeparator {");
  ("src/history_cell/session.rs", 52, "derive", "#[derive(Debug)]", "struct TooltipHistoryCell {");
  ("src/history_cell/session.rs", 93, "derive", "#[derive(Debug)]", "pub(crate) struct SessionNoticeCell(pub(crate) PlainHistoryCell);");
  ("src/history_cell/session.rs", 107, "derive", "#[derive(Debug)]", "pub(crate) struct ForkedThreadHistoryCell(pub(crate) PlainHistoryCell);");
  ("src/history_cell/session.rs", 120, "derive", "#[derive(Debug)]", "pub struct SessionInfoCell(CompositeHistoryCell);");
  ("src/history_cell/session.rs", 189, "expect", "#[expect( clippy::too_many_arguments, reason = \"keep local preferences separate while the legacy Config parameter is still required\" )]", "pub(crate) fn new_session_info(");
  ("src/history_cell/session.rs", 295, "derive", "#[derive(Debug)]", "pub(crate) struct ClearScreenHeader(pub(crate) SessionHeaderHistoryCell);");
  ("src/history_cell/session.rs", 317, "derive", "#[derive(Debug)]", "pub(crate) struct SessionHeaderHistoryCell {");
  ("src/history_cell/startup_warnings.rs", 9, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct StartupWarningsCell {");
  ("src/history_cell/warnings.rs", 10, "derive", "#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]", "pub(crate) enum WarningId {");
  ("src/history_cell/warnings.rs", 18, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct WarningEntry {");
  ("src/history_cell/warnings.rs", 43, "derive", "#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]", "pub(crate) enum WarningKey<'a> {");
  ("src/history_cell/warnings.rs", 49, "derive", "#[derive(Debug)]", "pub(crate) struct WarningHistoryCell {");
  ("src/hooks_rpc.rs", 18, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct HookTrustUpdate {");
  ("src/hooks_rpc.rs", 25, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) enum HooksListTarget {");
  ("src/ide_context/ipc.rs", 8, "cfg", "#[cfg(any(unix, windows))]", "use serde_json::Value;");
  ("src/ide_context/ipc.rs", 10, "cfg", "#[cfg(any(unix, windows, test))]", "use serde_json::json;");
  ("src/ide_context/ipc.rs", 20, "cfg", "#[cfg(any(unix, windows))]", "const MAX_IPC_FRAME_BYTES: usize = 256 * 1024 * 1024;");
  ("src/ide_context/ipc.rs", 22, "cfg", "#[cfg(any(unix, windows))]", "const TUI_SOURCE_CLIENT_ID: &str = \"codex-tui\";");
  ("src/ide_context/ipc.rs", 24, "cfg", "#[cfg(any(unix, windows))]", "const OPEN_IDE_HINT: &str =");
  ("src/ide_context/ipc.rs", 27, "cfg", "#[cfg(any(unix, windows))]", "const IDE_DID_NOT_PROVIDE_CONTEXT_HINT: &str = \"The IDE extension did not provide context.\";");
  ("src/ide_context/ipc.rs", 29, "cfg", "#[cfg(any(unix, windows))]", "const KEEP_TRYING_HINT: &str = \"Codex will keep trying on future messages.\";");
  ("src/ide_context/ipc.rs", 32, "derive", "#[derive(Debug, Error)]", "pub(crate) enum IdeContextError {");
  ("src/ide_context/ipc.rs", 34, "cfg", "#[cfg(any(unix, windows))]", "Connect(std::io::Error),");
  ("src/ide_context/ipc.rs", 35, "error", "#[error(\"failed to connect to IDE context provider: {0}\")]", "Connect(std::io::Error),");
  ("src/ide_context/ipc.rs", 37, "cfg", "#[cfg(any(unix, windows))]", "Send(std::io::Error),");
  ("src/ide_context/ipc.rs", 38, "error", "#[error(\"failed to request IDE context: {0}\")]", "Send(std::io::Error),");
  ("src/ide_context/ipc.rs", 40, "cfg", "#[cfg(any(unix, windows))]", "Read(std::io::Error),");
  ("src/ide_context/ipc.rs", 41, "error", "#[error(\"failed to read IDE context: {0}\")]", "Read(std::io::Error),");
  ("src/ide_context/ipc.rs", 43, "cfg", "#[cfg(any(unix, windows))]", "InvalidResponse(String),");
  ("src/ide_context/ipc.rs", 44, "error", "#[error(\"invalid IDE context response: {0}\")]", "InvalidResponse(String),");
  ("src/ide_context/ipc.rs", 46, "cfg", "#[cfg(any(unix, windows))]", "ResponseTooLarge,");
  ("src/ide_context/ipc.rs", 47, "error", "#[error(\"IDE context response exceeded maximum size\")]", "ResponseTooLarge,");
  ("src/ide_context/ipc.rs", 49, "cfg", "#[cfg(any(unix, windows))]", "RequestFailed(String),");
  ("src/ide_context/ipc.rs", 50, "error", "#[error(\"IDE context request failed\")]", "RequestFailed(String),");
  ("src/ide_context/ipc.rs", 52, "cfg", "#[cfg(not(any(unix, windows)))]", "UnsupportedPlatform,");
  ("src/ide_context/ipc.rs", 53, "error", "#[error(\"IDE context is not supported on this platform\")]", "UnsupportedPlatform,");
  ("src/ide_context/ipc.rs", 58, "cfg", "#[cfg(any(unix, windows))]", "pub(crate) fn user_facing_hint(&self) -> String {");
  ("src/ide_context/ipc.rs", 80, "cfg", "#[cfg(any(unix, windows))]", "pub(crate) fn prompt_skip_hint(&self) -> String {");
  ("src/ide_context/ipc.rs", 119, "cfg", "#[cfg(not(any(unix, windows)))]", "pub(crate) fn user_facing_hint(&self) -> String {");
  ("src/ide_context/ipc.rs", 124, "cfg", "#[cfg(not(any(unix, windows)))]", "pub(crate) fn prompt_skip_hint(&self) -> String {");
  ("src/ide_context/ipc.rs", 130, "cfg", "#[cfg(any(unix, windows))]", "fn hint_with_retry(message: &str) -> String {");
  ("src/ide_context/ipc.rs", 135, "cfg", "#[cfg(unix)]", "type IdeContextStream = UnixDeadlineStream;");
  ("src/ide_context/ipc.rs", 138, "cfg", "#[cfg(windows)]", "type IdeContextStream = super::windows_pipe::WindowsPipeStream;");
  ("src/ide_context/ipc.rs", 141, "cfg", "#[cfg(unix)]", "pub(crate) fn fetch_ide_context(");
  ("src/ide_context/ipc.rs", 158, "cfg", "#[cfg(windows)]", "pub(crate) fn fetch_ide_context(");
  ("src/ide_context/ipc.rs", 170, "cfg", "#[cfg(not(any(unix, windows)))]", "pub(crate) fn fetch_ide_context(");
  ("src/ide_context/ipc.rs", 178, "cfg", "#[cfg(unix)]", "fn primary_ipc_socket_path(codex_home: &Path) -> PathBuf {");
  ("src/ide_context/ipc.rs", 183, "cfg", "#[cfg(unix)]", "fn legacy_ipc_socket_paths(temp_dir: &Path, uid: libc::uid_t) -> Vec<PathBuf> {");
  ("src/ide_context/ipc.rs", 193, "cfg", "#[cfg(windows)]", "fn default_ipc_socket_path() -> PathBuf {");
  ("src/ide_context/ipc.rs", 198, "cfg", "#[cfg(not(any(unix, windows)))]", "fn default_ipc_socket_path() -> PathBuf {");
  ("src/ide_context/ipc.rs", 203, "cfg", "#[cfg(windows)]", "fn fetch_ide_context_from_socket(");
  ("src/ide_context/ipc.rs", 214, "cfg", "#[cfg(unix)]", "fn fetch_ide_context_from_unix_socket_paths(");
  ("src/ide_context/ipc.rs", 248, "cfg", "#[cfg(unix)]", "struct UnixDeadlineStream {");
  ("src/ide_context/ipc.rs", 254, "cfg", "#[cfg(unix)]", "impl UnixDeadlineStream {");
  ("src/ide_context/ipc.rs", 277, "cfg", "#[cfg(unix)]", "fn connect_unix_stream_before_deadline(");
  ("src/ide_context/ipc.rs", 320, "cfg", "#[cfg(unix)]", "fn unix_socket_addr(socket_path: &Path) -> std::io::Result<(libc::sockaddr_un, libc::socklen_t)> {");
  ("src/ide_context/ipc.rs", 347, "cfg", "#[cfg(any( target_os = \"macos\", target_os = \"freebsd\", target_os = \"openbsd\", target_os = \"netbsd\", target_os = \"dragonfly\" ))]", "{");
  ("src/ide_context/ipc.rs", 372, "cfg", "#[cfg(unix)]", "fn set_fd_close_on_exec(fd: libc::c_int) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 386, "cfg", "#[cfg(unix)]", "fn set_fd_nonblocking(fd: libc::c_int) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 400, "cfg", "#[cfg(unix)]", "fn is_in_progress_connect_error(error: &std::io::Error) -> bool {");
  ("src/ide_context/ipc.rs", 412, "cfg", "#[cfg(unix)]", "fn socket_error(fd: libc::c_int) -> std::io::Result<libc::c_int> {");
  ("src/ide_context/ipc.rs", 438, "cfg", "#[cfg(unix)]", "fn remaining_timeout(deadline: Instant) -> std::io::Result<Duration> {");
  ("src/ide_context/ipc.rs", 446, "cfg", "#[cfg(unix)]", "fn remaining_timeout_ms(deadline: Instant) -> std::io::Result<libc::c_int> {");
  ("src/ide_context/ipc.rs", 452, "cfg", "#[cfg(unix)]", "fn wait_for_fd_ready(");
  ("src/ide_context/ipc.rs", 489, "cfg", "#[cfg(unix)]", "impl std::io::Read for UnixDeadlineStream {");
  ("src/ide_context/ipc.rs", 507, "cfg", "#[cfg(unix)]", "impl std::io::Write for UnixDeadlineStream {");
  ("src/ide_context/ipc.rs", 530, "cfg", "#[cfg(unix)]", "fn validate_unix_socket_path(socket_path: &Path) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 565, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"android\"))]", "fn validate_unix_peer_owner(stream: &std::os::unix::net::UnixStream) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 593, "cfg", "#[cfg(any( target_os = \"macos\", target_os = \"freebsd\", target_os = \"openbsd\", target_os = \"netbsd\", target_os = \"dragonfly\" ))]", "fn validate_unix_peer_owner(stream: &std::os::unix::net::UnixStream) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 613, "cfg", "#[cfg(all( unix, not(any( target_os = \"linux\", target_os = \"android\", target_os = \"macos\", target_os = \"freebsd\", target_os = \"openbsd\", target_os = \"netbsd\", target_os = \"dragonfly\" )) ))]", "fn validate_unix_peer_owner(_stream: &std::os::unix::net::UnixStream) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 629, "cfg", "#[cfg(unix)]", "fn ensure_peer_uid_matches_current_user(peer_uid: libc::uid_t) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 640, "cfg", "#[cfg(windows)]", "fn connect_stream(");
  ("src/ide_context/ipc.rs", 649, "cfg", "#[cfg(any(unix, windows))]", "fn answer_unsupported_request<T: std::io::Write + ?Sized>(");
  ("src/ide_context/ipc.rs", 666, "cfg", "#[cfg(any(unix, windows))]", "fn fetch_ide_context_from_stream(");
  ("src/ide_context/ipc.rs", 679, "cfg", "#[cfg(any(unix, windows))]", "fn write_ide_context_request<T: std::io::Write + ?Sized>(");
  ("src/ide_context/ipc.rs", 698, "cfg", "#[cfg(any(unix, windows))]", "fn write_frame<T: std::io::Write + ?Sized>(stream: &mut T, message: &Value) -> std::io::Result<()> {");
  ("src/ide_context/ipc.rs", 717, "cfg", "#[cfg(any(unix, windows))]", "fn read_frame<T: std::io::Read + ?Sized>(");
  ("src/ide_context/ipc.rs", 735, "cfg", "#[cfg(any(unix, windows))]", "fn read_exact_before_deadline<T: std::io::Read + ?Sized>(");
  ("src/ide_context/ipc.rs", 764, "cfg", "#[cfg(any(unix, windows))]", "fn read_response_frame(");
  ("src/ide_context/ipc.rs", 812, "cfg", "#[cfg(any(unix, windows))]", "fn ensure_deadline_not_expired(deadline: Instant) -> Result<(), IdeContextError> {");
  ("src/ide_context/ipc.rs", 821, "cfg", "#[cfg(any(unix, windows))]", "fn timeout_error() -> IdeContextError {");
  ("src/ide_context/ipc.rs", 826, "cfg", "#[cfg(any(unix, windows))]", "fn deadline_timeout_io_error() -> std::io::Error {");
  ("src/ide_context/ipc.rs", 834, "cfg", "#[cfg(unix)]", "fn permission_denied_io_error(message: &'static str) -> std::io::Error {");
  ("src/ide_context/ipc.rs", 839, "cfg", "#[cfg(any(unix, windows))]", "fn extract_ide_context(response: Value) -> Result<IdeContext, IdeContextError> {");
  ("src/ide_context/ipc.rs", 855, "cfg", "#[cfg(any(unix, windows))]", "fn ensure_success_response(response: &Value) -> Result<(), IdeContextError> {");
  ("src/ide_context/ipc.rs", 875, "cfg", "#[cfg(unix)]", "use pretty_assertions::assert_eq;");
  ("src/ide_context/ipc.rs", 878, "cfg", "#[cfg(unix)]", "fn test_deadline() -> Instant {");
  ("src/ide_context/ipc.rs", 883, "cfg", "#[cfg(unix)]", "fn write_ide_context_response(");
  ("src/ide_context/ipc.rs", 1130, "cfg", "#[cfg(unix)]", "fn unix_deadline_stream_uses_remaining_deadline_for_blocking_reads() {");
  ("src/ide_context/ipc.rs", 1148, "cfg", "#[cfg(unix)]", "fn validate_unix_socket_path_rejects_unsafe_parent_directory() {");
  ("src/ide_context/ipc.rs", 1166, "cfg", "#[cfg(unix)]", "fn fetch_ide_context_uses_unregistered_request_route() {");
  ("src/ide_context.rs", 5, "cfg", "#[cfg(windows)]", "mod windows_pipe;");
  ("src/ide_context.rs", 14, "derive", "#[derive(Debug, Clone, Deserialize, PartialEq)]", "pub(crate) struct IdeContext {");
  ("src/ide_context.rs", 15, "serde", "#[serde(rename_all = \"camelCase\")]", "pub(crate) struct IdeContext {");
  ("src/ide_context.rs", 18, "serde", "#[serde(default)]", "open_tabs: Vec<FileDescriptor>,");
  ("src/ide_context.rs", 22, "derive", "#[derive(Debug, Clone, Deserialize, PartialEq)]", "struct ActiveFile {");
  ("src/ide_context.rs", 23, "serde", "#[serde(rename_all = \"camelCase\")]", "struct ActiveFile {");
  ("src/ide_context.rs", 25, "serde", "#[serde(flatten)]", "descriptor: FileDescriptor,");
  ("src/ide_context.rs", 28, "serde", "#[serde(default)]", "active_selection_content: String,");
  ("src/ide_context.rs", 30, "serde", "#[serde(default)]", "selections: Vec<Range>,");
  ("src/ide_context.rs", 34, "derive", "#[derive(Debug, Clone, Deserialize, PartialEq)]", "struct FileDescriptor {");
  ("src/ide_context.rs", 35, "serde", "#[serde(rename_all = \"camelCase\")]", "struct FileDescriptor {");
  ("src/ide_context.rs", 41, "derive", "#[derive(Debug, Clone, Deserialize, PartialEq)]", "struct Range {");
  ("src/ide_context.rs", 47, "derive", "#[derive(Debug, Clone, Deserialize, PartialEq)]", "struct Position {");
  ("src/image_decode/jpeg/entropy.rs", 13, "derive", "#[derive(Default)]", "pub(super) struct Bits<'a> {");
  ("src/image_decode/jpeg/entropy.rs", 48, "derive", "#[derive(Clone, Copy, Default)]", "pub(super) struct Huffman<'a> {");
  ("src/image_decode/jpeg.rs", 99, "derive", "#[derive(Default)]", "struct Decoder<'a> {");
  ("src/image_decode/jpeg.rs", 113, "derive", "#[derive(Default)]", "struct Plane {");
  ("src/inline_visualization.rs", 45, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct InlineVisualizationContext {");
  ("src/insert_history.rs", 52, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum HistoryLineWrapPolicy {");
  ("src/insert_history.rs", 63, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum InsertHistoryMode {");
  ("src/insert_history.rs", 435, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub struct SetScrollRegion(pub std::ops::Range<u16>);");
  ("src/insert_history.rs", 443, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> std::io::Result<()> {");
  ("src/insert_history.rs", 448, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/insert_history.rs", 455, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub struct ResetScrollRegion;");
  ("src/insert_history.rs", 463, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> std::io::Result<()> {");
  ("src/insert_history.rs", 468, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/key_hint.rs", 27, "cfg", "#[cfg(any(test, target_os = \"macos\"))]", "const MODIFIER_LABELS: [(KeyModifiers, &str); 4] = [");
  ("src/key_hint.rs", 34, "cfg", "#[cfg(not(any(test, target_os = \"macos\")))]", "const MODIFIER_LABELS: [(KeyModifiers, &str); 4] = [");
  ("src/key_hint.rs", 36, "cfg", "#[cfg(target_os = \"linux\")]", "(KeyModifiers::CONTROL, \"^\"),");
  ("src/key_hint.rs", 38, "cfg", "#[cfg(not(target_os = \"linux\"))]", "(KeyModifiers::CONTROL, \"ctrl\"),");
  ("src/key_hint.rs", 54, "derive", "#[derive(Clone, Copy, Debug, Eq)]", "pub(crate) struct KeyBinding {");
  ("src/key_hint.rs", 75, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "pub(crate) enum ShortcutHint {");
  ("src/key_hint.rs", 373, "cfg", "#[cfg(windows)]", "pub(crate) fn is_altgr(mods: KeyModifiers) -> bool {");
  ("src/key_hint.rs", 374, "inline", "#[inline]", "pub(crate) fn is_altgr(mods: KeyModifiers) -> bool {");
  ("src/key_hint.rs", 379, "cfg", "#[cfg(not(windows))]", "pub(crate) fn is_altgr(_mods: KeyModifiers) -> bool {");
  ("src/key_hint.rs", 380, "inline", "#[inline]", "pub(crate) fn is_altgr(_mods: KeyModifiers) -> bool {");
  ("src/key_hint.rs", 557, "cfg", "#[cfg(windows)]", "assert!(!has_ctrl_or_alt(KeyModifiers::CONTROL | KeyModifiers::ALT));");
  ("src/key_hint.rs", 559, "cfg", "#[cfg(not(windows))]", "assert!(has_ctrl_or_alt(KeyModifiers::CONTROL | KeyModifiers::ALT));");
  ("src/keymap/bindings.rs", 14, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "pub(crate) enum KeymapContext {");
  ("src/keymap/bindings.rs", 99, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "pub(crate) struct KeymapActionId {");
  ("src/keymap/bindings.rs", 187, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) struct RuntimeActionBinding<'a> {");
  ("src/keymap/chords.rs", 48, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) struct KeymapContextSet(u64);");
  ("src/keymap/chords.rs", 356, "derive", "#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]", "pub(crate) struct KeyChord {");
  ("src/keymap/chords.rs", 362, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct RuntimeChordBinding {");
  ("src/keymap/chords.rs", 418, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct RuntimeChordKeymap {");
  ("src/keymap/chords.rs", 636, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum KeyChordMatch {");
  ("src/keymap/chords.rs", 645, "derive", "#[derive(Clone, Copy, Debug)]", "pub(crate) struct PendingChord {");
  ("src/keymap/chords.rs", 710, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct KeyChordMatcher {");
  ("src/keymap/chords.rs", 1073, "cfg", "#[cfg(unix)]", "if strokes.contains(&crate::key_hint::ctrl(KeyCode::Char('z')).parts()) {");
  ("src/keymap/leader.rs", 60, "cfg", "#[cfg(unix)]", "if *prefix == key_hint::ctrl(KeyCode::Char('z')) {");
  ("src/keymap/vim_search.rs", 6, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct VimSearchKeymap {");
  ("src/keymap.rs", 98, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct RuntimeKeymap(Arc<RuntimeKeymapData>);");
  ("src/keymap.rs", 118, "derive", "#[derive(Debug)]", "pub(crate) struct RuntimeKeymapData {");
  ("src/keymap.rs", 136, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct AppKeymap {");
  ("src/keymap.rs", 192, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ChatKeymap {");
  ("src/keymap.rs", 236, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ComposerKeymap {");
  ("src/keymap.rs", 256, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct EditorKeymap {");
  ("src/keymap.rs", 285, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct VimNormalKeymap {");
  ("src/keymap.rs", 335, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct VimOperatorKeymap {");
  ("src/keymap.rs", 360, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct VimTextObjectKeymap {");
  ("src/keymap.rs", 374, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct PagerKeymap {");
  ("src/keymap.rs", 403, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum ListAction {");
  ("src/keymap.rs", 443, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ListKeymap {");
  ("src/keymap.rs", 520, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct AgentsKeymap {");
  ("src/keymap.rs", 554, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct ApprovalKeymap {");
  ("src/keymap.rs", 2275, "cfg", "#[cfg(windows)]", "key_hint::ctrl_alt(KeyCode::Char('~')),");
  ("src/keymap.rs", 2566, "cfg", "#[cfg(unix)]", "for (action, bindings) in [");
  ("src/keymap.rs", 3114, "cfg", "#[cfg(unix)]", "if bindings.contains(&key_hint::ctrl(KeyCode::Char('z'))) {");
  ("src/keymap.rs", 3716, "cfg", "#[cfg(windows)]", "{");
  ("src/keymap.rs", 4516, "cfg", "#[cfg(unix)]", "{");
  ("src/keymap.rs", 4564, "cfg", "#[cfg(windows)]", "{");
  ("src/keymap.rs", 4639, "cfg", "#[cfg(unix)]", "for action in [");
  ("src/keymap_setup/actions.rs", 21, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) struct KeymapActionDescriptor {");
  ("src/keymap_setup/actions.rs", 35, "derive", "#[derive(Clone, Copy, Debug)]", "enum KeymapActionFeature {");
  ("src/keymap_setup/actions.rs", 42, "derive", "#[derive(Clone, Copy, Debug, Default)]", "pub(crate) struct KeymapActionFilter {");
  ("src/keymap_setup/actions.rs", 397, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(super) enum KeymapDebugBindingSource {");
  ("src/keymap_setup/actions.rs", 414, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(super) struct KeymapDebugActionMatch {");
  ("src/keymap_setup/picker.rs", 40, "derive", "#[derive(Clone, Debug)]", "struct KeymapActionRow {");
  ("src/keymap_setup.rs", 75, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) enum KeymapEditOutcome {");
  ("src/lib.rs", 4, "recursion_limit", "#![recursion_limit = \"256\"]", "use crate::legacy_core::config::Config;");
  ("src/lib.rs", 5, "deny", "#![deny(clippy::print_stdout, clippy::print_stderr)]", "use crate::legacy_core::config::Config;");
  ("src/lib.rs", 6, "deny", "#![deny(clippy::disallowed_methods)]", "use crate::legacy_core::config::Config;");
  ("src/lib.rs", 202, "cfg", "#[cfg(any(not(debug_assertions), test))]", "mod npm_registry;");
  ("src/lib.rs", 280, "cfg", "#[cfg(not(debug_assertions))]", "pub use update_action::get_update_action;");
  ("src/lib.rs", 286, "cfg", "#[cfg(any(not(debug_assertions), test))]", "mod updates_cache;");
  ("src/lib.rs", 319, "allow", "#[allow(clippy::too_many_arguments)]", "async fn start_embedded_app_server(");
  ("src/lib.rs", 362, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum AppServerTarget {");
  ("src/lib.rs", 469, "cfg", "#[cfg(windows)]", "let (validated_path, _directory) =");
  ("src/lib.rs", 472, "cfg", "#[cfg(windows)]", "let validated_path = AbsolutePathBuf::from_absolute_path_checked(validated_path).ok()?;");
  ("src/lib.rs", 474, "cfg", "#[cfg(windows)]", "let probe_path = validated_path.as_path();");
  ("src/lib.rs", 476, "cfg", "#[cfg(not(windows))]", "let probe_path = socket_path.as_path();");
  ("src/lib.rs", 485, "cfg", "#[cfg(windows)]", "_stream.ensure_non_elevated_peer().ok()?;");
  ("src/lib.rs", 504, "allow", "#[allow(clippy::too_many_arguments)]", "async fn start_app_server(");
  ("src/lib.rs", 649, "allow", "#[allow(clippy::too_many_arguments)]", "async fn start_embedded_app_server_with<F, Fut>(");
  ("src/lib.rs", 894, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum LatestSessionLookupMode {");
  ("src/lib.rs", 977, "expect", "#[expect( clippy::too_many_arguments, reason = \"validate selection even after the picker connection is closed\" )]", "async fn resolve_startup_resume_or_fork_cwd(");
  ("src/lib.rs", 1144, "cfg", "#[cfg(target_os = \"macos\")]", "let loader_overrides_are_default =");
  ("src/lib.rs", 1161, "inline", "#[inline(never)]", "fn box_future<F: std::future::Future>(create: impl FnOnce() -> F) -> std::pin::Pin<Box<F>> {");
  ("src/lib.rs", 1182, "cfg", "#[cfg(not(target_os = \"linux\"))]", "system_motion::initialize().await;");
  ("src/lib.rs", 1187, "cfg", "#[cfg(target_os = \"linux\")]", "let mut motion = tokio::task::JoinSet::new();");
  ("src/lib.rs", 1189, "cfg", "#[cfg(target_os = \"linux\")]", "motion.spawn(system_motion::initialize());");
  ("src/lib.rs", 1192, "cfg", "#[cfg(target_os = \"linux\")]", "motion");
  ("src/lib.rs", 1211, "cfg", "#[cfg(target_os = \"linux\")]", "motion.shutdown().await;");
  ("src/lib.rs", 1247, "allow", "#[allow(clippy::too_many_arguments)]", "async fn run_ratatui_app(");
  ("src/lib.rs", 1311, "cfg", "#[cfg(not(debug_assertions))]", "{");
  ("src/lib.rs", 1476, "cfg", "#[cfg(target_os = \"windows\")]", "let mut trust_decision_was_made = false;");
  ("src/lib.rs", 1567, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/lib.rs", 2171, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/lib.rs", 2291, "cfg", "#[cfg(target_os = \"windows\")]", "let should_prompt_windows_sandbox_nux_at_startup = trust_decision_was_made;");
  ("src/lib.rs", 2293, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let should_prompt_windows_sandbox_nux_at_startup = false;");
  ("src/lib.rs", 2642, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum LoginStatus {");
  ("src/lib.rs", 2683, "allow", "#[allow(clippy::too_many_arguments)]", "async fn load_config_or_exit_with_fallback_cwd(");
  ("src/lib.rs", 2693, "allow", "#[allow(clippy::print_stderr)]", "match load_config_with_worktree_source_policy(");
  ("src/lib.rs", 2717, "allow", "#[allow(clippy::too_many_arguments)]", "async fn load_config_with_worktree_source_policy(");
  ("src/lib.rs", 2751, "allow", "#[allow(clippy::print_stderr)]", "async fn load_bootstrap_config_or_exit(");
  ("src/live_wrap.rs", 5, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub struct Row {");
  ("src/local_chatgpt_auth.rs", 10, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct LocalChatgptAuth {");
  ("src/local_chatgpt_auth.rs", 78, "derive", "#[derive(Serialize)]", "struct Header {");
  ("src/local_settings.rs", 22, "derive", "#[derive(Clone, Debug, PartialEq)]", "pub(crate) struct LocalSettings {");
  ("src/main.rs", 3, "recursion_limit", "#![recursion_limit = \"256\"]", "use clap::Parser;");
  ("src/main.rs", 15, "derive", "#[derive(Parser, Debug)]", "struct TopCli {");
  ("src/main.rs", 17, "clap", "#[clap(flatten)]", "config_overrides: CliConfigOverrides,");
  ("src/main.rs", 20, "clap", "#[clap(flatten)]", "inner: Cli,");
  ("src/managed_worktree_tools.rs", 35, "derive", "#[derive(Clone)]", "pub(crate) struct ManagedWorktreeTools {");
  ("src/managed_worktree_tools.rs", 49, "derive", "#[derive(Deserialize)]", "struct CreateArguments {");
  ("src/managed_worktree_tools.rs", 50, "serde", "#[serde(deny_unknown_fields)]", "struct CreateArguments {");
  ("src/managed_worktree_tools.rs", 52, "serde", "#[serde(rename = \"ref\")]", "revision: Option<String>,");
  ("src/managed_worktree_tools.rs", 54, "serde", "#[serde(rename = \"allowAsync\", alias = \"async\")]", "asynchronous: bool,");
  ("src/managed_worktree_tools.rs", 58, "derive", "#[derive(Deserialize)]", "struct StatusArguments {");
  ("src/managed_worktree_tools.rs", 59, "serde", "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]", "struct StatusArguments {");
  ("src/managed_worktree_tools.rs", 64, "derive", "#[derive(Deserialize)]", "struct ListArguments {");
  ("src/managed_worktree_tools.rs", 65, "serde", "#[serde(deny_unknown_fields)]", "struct ListArguments {");
  ("src/markdown.rs", 205, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) enum CopyTarget {");
  ("src/markdown_copy/block.rs", 9, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) struct Block {");
  ("src/markdown_copy/block.rs", 17, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum Kind {");
  ("src/markdown_copy/block.rs", 42, "derive", "#[derive(Default)]", "pub(crate) struct Stack {");
  ("src/markdown_copy/table.rs", 23, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct TableLine {");
  ("src/markdown_copy/table.rs", 34, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "struct Fragment {");
  ("src/markdown_copy.rs", 22, "derive", "#[derive(Clone)]", "pub(crate) struct SourceBlock {");
  ("src/markdown_copy.rs", 42, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum SelectionOutput {");
  ("src/markdown_copy.rs", 83, "derive", "#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]", "pub(crate) enum Inline {");
  ("src/markdown_copy.rs", 125, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(crate) struct CopyLine {");
  ("src/markdown_copy.rs", 186, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct MarkdownImage {");
  ("src/markdown_render/list_spacing.rs", 6, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum ListSpacing {");
  ("src/markdown_render/list_spacing.rs", 9, "default", "#[default]", "AfterMultiline,");
  ("src/markdown_render/list_spacing.rs", 17, "derive", "#[derive(Default)]", "pub(super) struct UniformList {");
  ("src/markdown_render/local_links.rs", 30, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]", "pub(crate) struct SourcePoint {");
  ("src/markdown_render/local_links.rs", 37, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]", "pub(crate) struct SourceLocation {");
  ("src/markdown_render/local_links.rs", 83, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct FileLink {");
  ("src/markdown_render/local_links.rs", 92, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum PreviewTarget {");
  ("src/markdown_render/local_links.rs", 142, "cfg", "#[cfg(windows)]", "if !matches!(resolved.components().next(), Some(std::path::Component::Prefix(p))");
  ("src/markdown_render/math/render.rs", 67, "derive", "#[derive(Debug, PartialEq)]", "pub(super) struct RenderedMath {");
  ("src/markdown_render/math/render.rs", 74, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum MathMode {");
  ("src/markdown_render/math/render.rs", 104, "derive", "#[derive(Clone, Copy, PartialEq)]", "enum SequenceEnd {");
  ("src/markdown_render/preferences.rs", 8, "cfg", "#[cfg(not(test))]", "static RENDERING: std::sync::LazyLock<std::sync::RwLock<TuiRendering>> =");
  ("src/markdown_render/preferences.rs", 18, "cfg", "#[cfg(not(test))]", "{");
  ("src/markdown_render/preferences.rs", 29, "cfg", "#[cfg(not(test))]", "{");
  ("src/markdown_render/preferences.rs", 46, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq, strum_macros::FromRepr)]", "pub(crate) enum DocumentLinks {");
  ("src/markdown_render/preferences.rs", 47, "repr", "#[repr(u8)]", "pub(crate) enum DocumentLinks {");
  ("src/markdown_render/preferences.rs", 66, "cfg", "#[cfg(not(test))]", "static DOCUMENT_LINKS: std::sync::atomic::AtomicU8 =");
  ("src/markdown_render/preferences.rs", 75, "cfg", "#[cfg(not(test))]", "DOCUMENT_LINKS.store(mode as u8, std::sync::atomic::Ordering::Relaxed);");
  ("src/markdown_render/preferences.rs", 108, "cfg", "#[cfg(not(test))]", "{");
  ("src/markdown_render.rs", 315, "derive", "#[derive(Clone, Debug)]", "struct IndentContext {");
  ("src/markdown_render.rs", 343, "derive", "#[derive(Clone, Debug, Default)]", "struct SpanColumns {");
  ("src/markdown_render.rs", 377, "derive", "#[derive(Clone, Debug, Default)]", "struct TableCell {");
  ("src/markdown_render.rs", 386, "inline", "#[inline]", "fn ensure_line(&mut self) {");
  ("src/markdown_render.rs", 412, "inline", "#[inline]", "fn hard_break(&mut self) {");
  ("src/markdown_render.rs", 440, "derive", "#[derive(Debug)]", "struct TableBodyRow {");
  ("src/markdown_render.rs", 446, "derive", "#[derive(Debug)]", "struct TableState {");
  ("src/markdown_render.rs", 487, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum TableColumnKind {");
  ("src/markdown_render.rs", 501, "derive", "#[derive(Clone, Debug)]", "struct TableColumnMetrics {");
  ("src/markdown_render.rs", 608, "derive", "#[derive(Clone, Debug)]", "struct LinkState {");
  ("src/markdown_render.rs", 2465, "inline", "#[inline]", "fn spans_display_width(spans: &[Span<'_>]) -> usize {");
  ("src/markdown_render.rs", 2473, "inline", "#[inline]", "fn line_display_width(line: &Line<'_>) -> usize {");
  ("src/markdown_render.rs", 2478, "inline", "#[inline]", "fn cell_display_width(cell: &TableCell) -> usize {");
  ("src/markdown_render.rs", 2487, "inline", "#[inline]", "fn longest_token_width(text: &str) -> usize {");
  ("src/markdown_stream.rs", 47, "cfg", "#[cfg(not(test))]", "let _ = cwd;");
  ("src/mention_codec.rs", 298, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct LinkedMention {");
  ("src/mention_codec.rs", 305, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct DecodedHistoryText {");
  ("src/mention_codec.rs", 312, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum HistoryMentionMode {");
  ("src/mention_codec.rs", 318, "allow", "#[allow(dead_code)]", "pub(crate) fn encode_history_mentions(text: &str, mentions: &[LinkedMention]) -> String {");
  ("src/model_catalog.rs", 19, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ModelListWarning {");
  ("src/model_catalog.rs", 37, "derive", "#[derive(Debug, Default, Clone)]", "pub(crate) enum ProviderChange {");
  ("src/model_catalog.rs", 39, "default", "#[default]", "Unchanged,");
  ("src/model_catalog.rs", 166, "derive", "#[derive(Clone, Default)]", "pub(crate) struct ProviderCatalogs {");
  ("src/model_catalog.rs", 172, "derive", "#[derive(Clone, Default)]", "pub(crate) struct ModelSnapshot {");
  ("src/model_catalog.rs", 285, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct ModelCatalog {");
  ("src/model_migration.rs", 33, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ModelMigrationOutcome {");
  ("src/model_migration.rs", 40, "derive", "#[derive(Clone)]", "pub(crate) struct ModelMigrationCopy {");
  ("src/model_migration.rs", 48, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum MigrationMenuOption {");
  ("src/model_migration.rs", 67, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn migration_copy_for_models(");
  ("src/motion.rs", 16, "path", "#[path = \"shimmer.rs\"]", "mod shimmer;");
  ("src/motion.rs", 22, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum MotionMode {");
  ("src/motion.rs", 38, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ReducedMotionIndicator {");
  ("src/multi_agents.rs", 7, "path", "#[path = \"multi_agents_history.rs\"]", "mod history;");
  ("src/multi_agents.rs", 29, "cfg", "#[cfg(target_os = \"macos\")]", "use crossterm::event::KeyEventKind;");
  ("src/multi_agents.rs", 31, "cfg", "#[cfg(target_os = \"macos\")]", "use crossterm::event::KeyModifiers;");
  ("src/multi_agents.rs", 42, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct AgentPickerThreadEntry {");
  ("src/multi_agents.rs", 56, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct SubAgentActivityDisplay {");
  ("src/multi_agents.rs", 63, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(crate) struct AgentMetadata {");
  ("src/multi_agents.rs", 80, "derive", "#[derive(Clone, Copy)]", "struct AgentLabel<'a> {");
  ("src/multi_agents.rs", 87, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) struct SpawnRequestSummary {");
  ("src/multi_agents.rs", 151, "cfg", "#[cfg(target_os = \"macos\")]", "fn previous_agent_word_motion_fallback(");
  ("src/multi_agents.rs", 172, "cfg", "#[cfg(not(target_os = \"macos\"))]", "fn previous_agent_word_motion_fallback(");
  ("src/multi_agents.rs", 180, "cfg", "#[cfg(target_os = \"macos\")]", "fn next_agent_word_motion_fallback(key_event: KeyEvent, allow_word_motion_fallback: bool) -> bool {");
  ("src/multi_agents.rs", 198, "cfg", "#[cfg(not(target_os = \"macos\"))]", "fn next_agent_word_motion_fallback(");
  ("src/multi_agents.rs", 667, "allow", "#[allow(clippy::disallowed_methods)]", "CollabAgentStatus::Interrupted => vec![Span::from(\"Interrupted\").yellow()],");
  ("src/multi_agents.rs", 708, "cfg", "#[cfg(target_os = \"macos\")]", "use crossterm::event::KeyEvent;");
  ("src/multi_agents.rs", 710, "cfg", "#[cfg(target_os = \"macos\")]", "use crossterm::event::KeyModifiers;");
  ("src/multi_agents.rs", 937, "cfg", "#[cfg(target_os = \"macos\")]", "fn agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed() {");
  ("src/multi_agents.rs", 966, "cfg", "#[cfg(not(target_os = \"macos\"))]", "fn agent_shortcut_matches_option_arrows_only() {");
  ("src/multi_agents_history.rs", 6, "derive", "#[derive(Debug)]", "pub(crate) struct CollabHistoryCell {");
  ("src/multi_agents_history.rs", 12, "derive", "#[derive(Debug)]", "struct Unresolved {");
  ("src/named_session_lookup.rs", 17, "derive", "#[derive(Clone, Copy)]", "pub(super) enum SessionCollection {");
  ("src/named_session_lookup.rs", 23, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum LabelVerification {");
  ("src/named_session_lookup.rs", 30, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) enum AmbiguousSessionName {");
  ("src/named_session_lookup.rs", 32, "error", "#[error( \"Multiple sessions match '{name}' (including {first_id} and {second_id}); use a session UUID to disambiguate.\" )]", "Multiple {");
  ("src/named_session_lookup.rs", 40, "error", "#[error( \"Cannot verify a unique session label across server pages; matching session UUID: {0}. Use it only if this is the session you want.\" )]", "Paginated(String),");
  ("src/notifications/bel.rs", 8, "derive", "#[derive(Debug, Default)]", "pub struct BelBackend;");
  ("src/notifications/bel.rs", 18, "derive", "#[derive(Debug, Clone)]", "pub struct PostNotification;");
  ("src/notifications/bel.rs", 26, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> io::Result<()> {");
  ("src/notifications/bel.rs", 33, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/notifications/mod.rs", 12, "derive", "#[derive(Debug)]", "pub enum DesktopNotificationBackend {");
  ("src/notifications/osc.rs", 11, "derive", "#[derive(Debug, Clone, Copy)]", "pub(super) enum OscProtocol {");
  ("src/notifications/osc.rs", 17, "derive", "#[derive(Debug)]", "pub struct OscBackend {");
  ("src/notifications/osc.rs", 81, "cfg", "#[cfg(windows)]", "fn execute_winapi(&self) -> io::Result<()> {");
  ("src/notifications/osc.rs", 88, "cfg", "#[cfg(windows)]", "fn is_ansi_code_supported(&self) -> bool {");
  ("src/npm_registry.rs", 4, "cfg", "#[cfg(not(debug_assertions))]", "pub(crate) const PACKAGE_URL: &str = \"https://registry.npmjs.org/@openai%2fcodex\";");
  ("src/npm_registry.rs", 7, "derive", "#[derive(Deserialize, Debug, Clone)]", "pub(crate) struct NpmPackageInfo {");
  ("src/npm_registry.rs", 9, "serde", "#[serde(rename = \"dist-tags\")]", "dist_tags: HashMap<String, String>,");
  ("src/npm_registry.rs", 14, "derive", "#[derive(Deserialize, Debug, Clone)]", "struct NpmPackageVersionInfo {");
  ("src/npm_registry.rs", 19, "derive", "#[derive(Deserialize, Debug, Clone)]", "struct NpmPackageDist {");
  ("src/onboarding/auth.rs", 8, "allow", "#![allow(clippy::unwrap_used)]", "use codex_app_server_client::AppServerRequestHandle;");
  ("src/onboarding/auth.rs", 83, "derive", "#[derive(Clone)]", "pub(crate) enum SignInState {");
  ("src/onboarding/auth.rs", 87, "allow", "#[allow(dead_code)]", "ChatGptDeviceCode(ContinueWithDeviceCodeState),");
  ("src/onboarding/auth.rs", 109, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum SignInOption {");
  ("src/onboarding/auth.rs", 145, "derive", "#[derive(Clone, Default)]", "pub(crate) struct ApiKeyInputState {");
  ("src/onboarding/auth.rs", 151, "derive", "#[derive(Clone)]", "pub(crate) struct ContinueInBrowserState {");
  ("src/onboarding/auth.rs", 158, "derive", "#[derive(Clone)]", "pub(crate) struct ContinueWithDeviceCodeState {");
  ("src/onboarding/auth.rs", 308, "allow", "#[allow(dead_code)]", "pub(crate) struct AuthModeWidget {");
  ("src/onboarding/bedrock.rs", 44, "derive", "#[derive(Clone)]", "pub(super) struct BedrockState {");
  ("src/onboarding/bedrock.rs", 52, "derive", "#[derive(Clone)]", "enum BedrockView {");
  ("src/onboarding/bedrock.rs", 72, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum BedrockMethodList {");
  ("src/onboarding/bedrock.rs", 78, "derive", "#[derive(Clone)]", "enum BedrockCredential {");
  ("src/onboarding/bedrock.rs", 90, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum BedrockMethod {");
  ("src/onboarding/directory_trust.rs", 30, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) struct DirectoryTrustOptions<'a> {");
  ("src/onboarding/gcp.rs", 27, "derive", "#[derive(Clone, Default)]", "pub(super) struct GcpState {");
  ("src/onboarding/gcp.rs", 35, "derive", "#[derive(Clone, Default)]", "enum GcpView {");
  ("src/onboarding/gcp.rs", 37, "default", "#[default]", "Project,");
  ("src/onboarding/onboarding_screen.rs", 67, "path", "#[path = \"directory_trust.rs\"]", "mod directory_trust;");
  ("src/onboarding/onboarding_screen.rs", 72, "allow", "#[allow(clippy::large_enum_variant)]", "enum Step {");
  ("src/onboarding/onboarding_screen.rs", 89, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum StepState {");
  ("src/onboarding/onboarding_screen.rs", 122, "derive", "#[derive(Default)]", "pub(crate) struct OnboardingResult {");
  ("src/onboarding/onboarding_screen.rs", 129, "derive", "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]", "struct TextEntryContext {");
  ("src/onboarding/onboarding_screen.rs", 163, "cfg", "#[cfg(target_os = \"windows\")]", "let show_windows_create_sandbox_hint = if show_trust_screen");
  ("src/onboarding/onboarding_screen.rs", 177, "cfg", "#[cfg(not(target_os = \"windows\"))]", "let show_windows_create_sandbox_hint = false;");
  ("src/onboarding/provider_setup.rs", 22, "derive", "#[derive(Clone)]", "pub(crate) struct ProviderInput(Arc<Mutex<TextArea>>);");
  ("src/onboarding/trust_directory.rs", 43, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum TrustCancelAction {");
  ("src/onboarding/trust_directory.rs", 51, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub enum TrustDirectorySelection {");
  ("src/onboarding/trust_directory.rs", 155, "allow", "#[allow(clippy::disallowed_methods)]", "let git_root_warning = (!self.restricted && self.cwd != self.trust_target).then(|| {");
  ("src/open_in_codex.rs", 25, "derive", "#[derive(Debug)]", "pub(crate) struct DocumentRequest {");
  ("src/open_in_codex.rs", 33, "derive", "#[derive(Deserialize)]", "struct Arguments {");
  ("src/open_in_codex.rs", 34, "serde", "#[serde(deny_unknown_fields)]", "struct Arguments {");
  ("src/open_in_codex.rs", 39, "derive", "#[derive(Deserialize)]", "enum Target {");
  ("src/open_in_codex.rs", 40, "serde", "#[serde(tag = \"type\", rename_all = \"camelCase\", deny_unknown_fields)]", "enum Target {");
  ("src/open_in_codex.rs", 44, "serde", "#[serde(default, deserialize_with = \"deserialize_line\")]", "line: Option<NonZeroUsize>,");
  ("src/oss_selection.rs", 48, "derive", "#[derive(Clone)]", "pub(crate) enum ProviderStatus {");
  ("src/oss_selection.rs", 292, "allow", "#[allow(deprecated)]", "let client = HttpClientBuilder::new().build_direct_with_custom_ca_fallback();");
  ("src/oss_selection.rs", 450, "allow", "#[allow(deprecated)]", "let client = HttpClientBuilder::new().build_direct_with_custom_ca_fallback();");
  ("src/pager_overlay/transcript.rs", 43, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) struct DotPanel {");
  ("src/pager_overlay.rs", 407, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) enum TranscriptHistoryState {");
  ("src/pager_overlay.rs", 409, "default", "#[default]", "Idle,");
  ("src/permission_discovery.rs", 26, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct PermissionDiscovery {");
  ("src/pets/ambient.rs", 28, "cfg", "#[cfg(not(test))]", "use super::image_protocol::ProtocolSelection;");
  ("src/pets/ambient.rs", 43, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum PetNotificationKind {");
  ("src/pets/ambient.rs", 89, "derive", "#[derive(Debug, Clone)]", "struct PetNotification {");
  ("src/pets/ambient.rs", 112, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct AmbientPetDraw {");
  ("src/pets/ambient.rs", 131, "derive", "#[derive(Debug)]", "pub(crate) struct AmbientPet {");
  ("src/pets/ambient.rs", 374, "cfg", "#[cfg(not(test))]", "fn default_image_support() -> PetImageSupport {");
  ("src/pets/ambient.rs", 384, "derive", "#[derive(Debug, Clone, Copy)]", "struct ImageSize {");
  ("src/pets/ambient.rs", 391, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct AnimationFrameTick {");
  ("src/pets/catalog.rs", 17, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(super) struct BuiltinPet {");
  ("src/pets/image_protocol.rs", 30, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum ProtocolSelection {");
  ("src/pets/image_protocol.rs", 64, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum KittyPlacement {");
  ("src/pets/image_protocol.rs", 204, "serial", "#[serial]", "fn kitty_png_transmission_encodes_inline_data() {");
  ("src/pets/image_protocol.rs", 245, "serial", "#[serial]", "fn tmux_passthrough_wraps_and_escapes_control_sequence() {");
  ("src/pets/image_protocol.rs", 294, "serial", "#[serial]", "fn explicit_protocol_still_resolves_inside_tmux() {");
  ("src/pets/image_protocol.rs", 326, "serial", "#[serial]", "fn kitty_file_png_transmission_encodes_local_file_reference() {");
  ("src/pets/mod.rs", 48, "cfg", "#[cfg(not(test))]", "pub(crate) use image_protocol::detect_pet_image_support;");
  ("src/pets/mod.rs", 100, "derive", "#[derive(Debug)]", "pub(crate) enum PetImageRenderError {");
  ("src/pets/mod.rs", 162, "derive", "#[derive(Debug, Default, PartialEq, Eq)]", "pub(crate) struct PetImageRenderState {");
  ("src/pets/mod.rs", 285, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "struct SixelClearArea {");
  ("src/pets/model.rs", 32, "derive", "#[derive(Debug, Clone)]", "pub struct AnimationFrame {");
  ("src/pets/model.rs", 38, "derive", "#[derive(Debug, Clone)]", "pub struct Animation {");
  ("src/pets/model.rs", 60, "derive", "#[derive(Debug, Clone)]", "pub struct Pet {");
  ("src/pets/model.rs", 115, "derive", "#[derive(Debug, Deserialize)]", "struct PetFile {");
  ("src/pets/model.rs", 117, "serde", "#[serde(default)]", "id: Option<String>,");
  ("src/pets/model.rs", 119, "serde", "#[serde(default, rename = \"displayName\")]", "display_name: Option<String>,");
  ("src/pets/model.rs", 121, "serde", "#[serde(default)]", "description: Option<String>,");
  ("src/pets/model.rs", 123, "serde", "#[serde(default, rename = \"spritesheetPath\")]", "spritesheet_path: Option<String>,");
  ("src/pets/model.rs", 126, "serde", "#[serde(default)]", "animations: HashMap<String, AnimationSpec>,");
  ("src/pets/model.rs", 130, "derive", "#[derive(Debug, Clone, Copy, Deserialize)]", "struct FrameSpec {");
  ("src/pets/model.rs", 153, "derive", "#[derive(Debug, Deserialize)]", "struct AnimationSpec {");
  ("src/pets/model.rs", 155, "serde", "#[serde(default)]", "frames: Vec<usize>,");
  ("src/pets/model.rs", 158, "serde", "#[serde(rename = \"loop\")]", "loop_animation: Option<bool>,");
  ("src/pets/model.rs", 160, "serde", "#[serde(default)]", "fallback: String,");
  ("src/pets/picker.rs", 31, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "struct PetPickerEntry {");
  ("src/pets/preview.rs", 22, "derive", "#[derive(Debug, Clone, Default)]", "pub(crate) struct PetPickerPreviewState {");
  ("src/pets/preview.rs", 84, "derive", "#[derive(Debug, Default)]", "struct PetPickerPreviewInner {");
  ("src/pets/preview.rs", 90, "derive", "#[derive(Debug, Default)]", "enum PetPickerPreviewStatus {");
  ("src/pets/preview.rs", 92, "default", "#[default]", "Hidden,");
  ("src/projectless.rs", 15, "derive", "#[derive(Default)]", "pub(crate) struct AppliedDefaults {");
  ("src/projectless.rs", 93, "cfg", "#[cfg(target_os = \"windows\")]", "if config.effective_local_windows_sandbox_type() == codex_sandboxing::SandboxType::None {");
  ("src/reactive/edits.rs", 24, "derive", "#[derive(Debug)]", "pub(crate) struct Saved {");
  ("src/reactive/task.rs", 13, "must_use", "#[must_use = \"store the task in the view that should receive its result\"]", "pub(crate) struct Task<T>(RemoteHandle<T>);");
  ("src/reactive/task.rs", 39, "derive", "#[derive(Default)]", "pub(crate) struct OrderedStarts(Option<mpsc::UnboundedSender<BoxFuture<'static, ()>>>);");
  ("src/realtime_call.rs", 29, "path", "#[path = \"live_call.rs\"]", "mod live_call;");
  ("src/realtime_call.rs", 34, "derive", "#[derive(Default)]", "pub(crate) struct Client {");
  ("src/recap/display.rs", 33, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) struct Viewport {");
  ("src/recap/display.rs", 56, "derive", "#[derive(Default)]", "pub(super) struct Overlay {");
  ("src/recap/display.rs", 80, "derive", "#[derive(Default)]", "pub(super) struct Blossom {");
  ("src/recap/film.rs", 6, "derive", "#[derive(Clone, Copy, Debug, PartialEq)]", "pub(super) enum Scene {");
  ("src/recap/film.rs", 25, "derive", "#[derive(Default)]", "pub(super) struct Film {");
  ("src/recap/history/compact.rs", 16, "derive", "#[derive(Deserialize)]", "struct Record<T> {");
  ("src/recap/history/compact.rs", 22, "derive", "#[derive(Deserialize)]", "struct Call {");
  ("src/recap/history/compact.rs", 27, "derive", "#[derive(Deserialize)]", "struct Completed {");
  ("src/recap/history/compact.rs", 32, "derive", "#[derive(Deserialize)]", "struct Item {");
  ("src/recap/history.rs", 40, "derive", "#[derive(Default, Debug)]", "pub(super) struct Stats {");
  ("src/recap/history.rs", 106, "derive", "#[derive(Default)]", "struct Thread {");
  ("src/recap/history.rs", 118, "derive", "#[derive(Hash, PartialEq, Eq)]", "enum Submission {");
  ("src/recap/mod.rs", 20, "cfg", "#[cfg(any(target_os = \"macos\", all(windows, target_env = \"msvc\")))]", "mod audio;");
  ("src/recap/mod.rs", 22, "cfg", "#[cfg(not(any(target_os = \"macos\", all(windows, target_env = \"msvc\"))))]", "mod audio {");
  ("src/recap/mod.rs", 44, "cfg", "#[cfg(any(target_os = \"macos\", all(windows, target_env = \"msvc\")))]", "mod score;");
  ("src/recap/mod.rs", 66, "derive", "#[derive(Debug)]", "pub(crate) enum Action {");
  ("src/recap/ocean/colony/curl.rs", 88, "inline", "#[inline(never)]", "fn back(&self, k: usize, offset: f64, along: f64) -> Point {");
  ("src/recap/ocean/colony/curl.rs", 99, "inline", "#[inline(never)]", "fn head(&self, distance: f64, surface: f64) -> Point {");
  ("src/recap/ocean/colony.rs", 20, "inline", "#[inline(never)]", "fn dot(&mut self, x: usize, y: usize, color: Color, alpha: f64) {");
  ("src/recap/ocean/colony.rs", 32, "inline", "#[inline(never)]", "fn polygon(&mut self, path: &[Point], color: Color, alpha: f64) {");
  ("src/recap/ocean/colony.rs", 68, "inline", "#[inline(never)]", "fn line(&mut self, path: &[Point], color: Color, stroke: f64, alpha: f64) {");
  ("src/recap/ocean/colony.rs", 90, "inline", "#[inline(never)]", "fn ellipse(&mut self, (x, y): Point, (rx, ry): Point, angle: f64, color: Color, alpha: f64) {");
  ("src/recap/ocean/colony.rs", 114, "inline", "#[inline(never)]", "fn glow(&mut self, (x, y): Point, rx: f64, ry: f64, color: Color, alpha: f64) {");
  ("src/recap/player.rs", 45, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Loading {");
  ("src/recap/player.rs", 338, "derive", "#[derive(Clone, Copy, PartialEq)]", "pub(super) enum Hint {");
  ("src/recap/player.rs", 390, "derive", "#[derive(Clone, Copy)]", "enum Frame<'a> {");
  ("src/recap/score.rs", 8, "derive", "#[derive(Clone, Copy)]", "enum Voice {");
  ("src/recap/tools.rs", 25, "derive", "#[derive(Default)]", "pub(super) struct Tools {");
  ("src/render/highlight.rs", 40, "cfg", "#[cfg(not(test))]", "use std::sync::atomic::AtomicU64;");
  ("src/render/highlight.rs", 42, "cfg", "#[cfg(not(test))]", "use std::sync::atomic::Ordering;");
  ("src/render/highlight.rs", 57, "path", "#[path = \"highlight_streaming.rs\"]", "mod streaming;");
  ("src/render/highlight.rs", 65, "cfg", "#[cfg(not(test))]", "static THEME: OnceLock<RwLock<Theme>> = OnceLock::new();");
  ("src/render/highlight.rs", 67, "cfg", "#[cfg(not(test))]", "static THEME_REVISION: AtomicU64 = AtomicU64::new(0);");
  ("src/render/highlight.rs", 113, "cfg", "#[cfg(not(test))]", "let initialized = THEME.get().is_some();");
  ("src/render/highlight.rs", 255, "cfg", "#[cfg(not(test))]", "{");
  ("src/render/highlight.rs", 275, "cfg", "#[cfg(not(test))]", "THEME_REVISION.fetch_add(1, Ordering::Release);");
  ("src/render/highlight.rs", 283, "cfg", "#[cfg(not(test))]", "{");
  ("src/render/highlight.rs", 306, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum DiffScopeBackground {");
  ("src/render/highlight.rs", 322, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(crate) struct DiffScopeBackgrounds {");
  ("src/render/highlight.rs", 538, "allow", "#[allow(clippy::disallowed_methods)]", "fn ansi_palette_color(index: u8) -> RtColor {");
  ("src/render/highlight.rs", 567, "allow", "#[allow(clippy::disallowed_methods)]", "pub(crate) fn convert_syntect_color(color: SyntectColor) -> Option<RtColor> {");
  ("src/render/highlight.rs", 1038, "allow", "#[allow(clippy::disallowed_methods)]", "fn style_conversion_correctness() {");
  ("src/render/mod.rs", 8, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub struct Insets {");
  ("src/rendered_selection.rs", 24, "derive", "#[derive(Default)]", "pub(crate) struct RenderedSelection {");
  ("src/resume_permissions.rs", 16, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) struct ResumePermissions {");
  ("src/resume_permissions.rs", 70, "derive", "#[derive(Clone, Debug, Default, PartialEq, Eq)]", "pub(crate) struct ForkPermissions {");
  ("src/resume_picker/archive.rs", 19, "derive", "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", "pub(super) enum ArchiveState {");
  ("src/resume_picker/archive.rs", 21, "default", "#[default]", "Idle,");
  ("src/resume_picker/catalog.rs", 11, "derive", "#[derive(Default)]", "pub(super) struct ThreadCatalog {");
  ("src/resume_picker/catalog.rs", 17, "derive", "#[derive(Default)]", "struct Source {");
  ("src/resume_picker/page_loading.rs", 11, "derive", "#[derive(Default)]", "pub(super) struct PageCwdFilter {");
  ("src/resume_picker/page_loading.rs", 44, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum PageLoadMode {");
  ("src/resume_picker/page_loading.rs", 61, "derive", "#[derive(Clone, Copy, Debug)]", "enum LoadingState {");
  ("src/resume_picker/page_loading.rs", 67, "derive", "#[derive(Clone, Copy, Debug)]", "pub(super) struct PendingLoad {");
  ("src/resume_picker.rs", 97, "path", "#[path = \"resume_picker_transcript_preview.rs\"]", "mod transcript_preview;");
  ("src/resume_picker.rs", 116, "derive", "#[derive(Debug, Clone)]", "pub struct SessionTarget {");
  ("src/resume_picker.rs", 145, "derive", "#[derive(Debug, Clone)]", "pub enum SessionSelection {");
  ("src/resume_picker.rs", 154, "derive", "#[derive(Clone, Copy, Debug)]", "pub enum SessionPickerAction {");
  ("src/resume_picker.rs", 160, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub enum SessionPickerLaunchContext {");
  ("src/resume_picker.rs", 191, "derive", "#[derive(Clone)]", "struct PageLoadRequest {");
  ("src/resume_picker.rs", 232, "derive", "#[derive(Clone)]", "enum ProviderFilter {");
  ("src/resume_picker.rs", 241, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum SessionFilterMode {");
  ("src/resume_picker.rs", 275, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum SessionStatus {");
  ("src/resume_picker.rs", 281, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum ToolbarControl {");
  ("src/resume_picker.rs", 312, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum SessionListDensity {");
  ("src/resume_picker.rs", 393, "derive", "#[derive(Clone)]", "enum PageCursor {");
  ("src/resume_picker.rs", 474, "derive", "#[derive(Clone)]", "struct SessionPickerViewPersistence {");
  ("src/resume_picker.rs", 804, "cfg", "#[cfg(unix)]", "if let Some(message) = alt.tui.event_broker.take_suspend_timeout_message() {");
  ("src/resume_picker.rs", 1212, "derive", "#[derive(Clone, Copy, Debug)]", "enum SearchState {");
  ("src/resume_picker.rs", 1218, "derive", "#[derive(Clone)]", "enum TranscriptPreviewState {");
  ("src/resume_picker.rs", 1236, "derive", "#[derive(Clone, Debug, Eq, PartialEq)]", "pub(crate) struct TranscriptPreviewLine {");
  ("src/resume_picker.rs", 1242, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum TranscriptPreviewSpeaker {");
  ("src/resume_picker.rs", 1296, "derive", "#[derive(Clone)]", "struct Row {");
  ("src/resume_picker.rs", 1311, "derive", "#[derive(Clone, Debug, Eq, Hash, PartialEq)]", "enum SeenRowKey {");
  ("src/resume_picker.rs", 2716, "cfg_attr", "#[cfg_attr(not(test), allow(dead_code))]", "fn parse_timestamp_str(ts: &str) -> Option<DateTime<Utc>> {");
  ("src/resume_picker.rs", 3256, "derive", "#[derive(Clone, Copy)]", "enum FooterHintLabelMode {");
  ("src/resume_picker.rs", 5383, "cfg", "#[cfg(unix)]", "{");
  ("src/screen_reader.rs", 111, "cfg", "#[cfg(any(target_os = \"macos\", windows))]", "async fn detect() -> bool {");
  ("src/screen_reader.rs", 119, "cfg", "#[cfg(target_os = \"macos\")]", "let detected = objc2_app_kit::NSWorkspace::sharedWorkspace().isVoiceOverEnabled();");
  ("src/screen_reader.rs", 121, "cfg", "#[cfg(windows)]", "let detected = {");
  ("src/screen_reader.rs", 143, "cfg", "#[cfg(target_os = \"linux\")]", "async fn detect() -> bool {");
  ("src/screen_reader.rs", 182, "cfg", "#[cfg(not(any(target_os = \"macos\", target_os = \"linux\", windows)))]", "async fn detect() -> bool {");
  ("src/screen_reader.rs", 187, "cfg", "#[cfg(windows)]", "mod windows_screen_reader;");
  ("src/screen_reader.rs", 188, "path", "#[path = \"screen_reader_windows.rs\"]", "mod windows_screen_reader;");
  ("src/security_setup.rs", 17, "derive", "#[derive(Clone, Debug, Deserialize)]", "pub(crate) struct Notice {");
  ("src/security_setup.rs", 24, "derive", "#[derive(Clone, Debug, Deserialize)]", "pub(crate) struct Action {");
  ("src/security_setup.rs", 30, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct Identity {");
  ("src/service_tier_resolution.rs", 10, "derive", "#[derive(Clone, Copy, Default)]", "pub(crate) struct ServerServiceTiers {");
  ("src/session_archive_commands.rs", 45, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum DeleteConfirmation {");
  ("src/session_archive_commands.rs", 51, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub enum SessionArchiveAction {");
  ("src/session_archive_commands.rs", 237, "derive", "#[derive(PartialEq, Eq)]", "pub(super) enum SessionCommand {");
  ("src/session_lock/macos.rs", 12, "link", "#[link(name = \"CoreGraphics\", kind = \"framework\")]", "unsafe extern \"C\" {");
  ("src/session_lock.rs", 9, "cfg", "#[cfg(target_os = \"linux\")]", "mod linux;");
  ("src/session_lock.rs", 11, "cfg", "#[cfg(target_os = \"macos\")]", "mod macos;");
  ("src/session_lock.rs", 13, "cfg", "#[cfg(windows)]", "mod windows;");
  ("src/session_lock.rs", 16, "cfg", "#[cfg(target_os = \"macos\")]", "use macos::is_locked;");
  ("src/session_lock.rs", 18, "cfg", "#[cfg(windows)]", "use windows::is_locked;");
  ("src/session_lock.rs", 24, "cfg", "#[cfg(target_os = \"linux\")]", "return linux::observe().await;");
  ("src/session_lock.rs", 27, "cfg", "#[cfg(any(target_os = \"macos\", windows))]", "{");
  ("src/session_lock.rs", 43, "cfg", "#[cfg(not(any(target_os = \"linux\", target_os = \"macos\", windows)))]", "Ok(Box::pin(std::future::pending()))");
  ("src/session_logs/files.rs", 36, "cfg", "#[cfg(unix)]", "std::os::unix::fs::DirBuilderExt::mode(&mut builder, 0o700);");
  ("src/session_logs/files.rs", 45, "cfg", "#[cfg(unix)]", "cap_std::fs::DirBuilderExt::mode(builder, 0o700);");
  ("src/session_logs/files.rs", 142, "cfg", "#[cfg(unix)]", "cap_std::fs::OpenOptionsExt::mode(&mut options, 0o600);");
  ("src/session_logs/files.rs", 290, "cfg", "#[cfg(unix)]", "cap_std::fs::OpenOptionsExt::custom_flags(&mut options, libc::O_NONBLOCK | libc::O_NOCTTY);");
  ("src/session_queue_commands.rs", 164, "derive", "#[derive(Deserialize)]", "struct ReadResponse {");
  ("src/session_queue_commands.rs", 168, "derive", "#[derive(Deserialize)]", "struct Status {");
  ("src/session_resume.rs", 20, "derive", "#[derive(Debug, PartialEq, Eq)]", "pub(crate) enum ResolveCwdOutcome {");
  ("src/session_start.rs", 16, "derive", "#[derive(Clone)]", "pub(crate) enum SessionStartAction {");
  ("src/session_start.rs", 67, "derive", "#[derive(Debug)]", "pub(crate) enum SessionStartOutcome {");
  ("src/session_state.rs", 19, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct SessionNetworkProxyRuntime {");
  ("src/session_state.rs", 25, "derive", "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]", "pub(crate) struct MessageHistoryMetadata {");
  ("src/session_state.rs", 33, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct ConfirmedPermissions {");
  ("src/session_state.rs", 95, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct ThreadSessionState {");
  ("src/session_state.rs", 137, "derive", "#[derive(Debug, Clone, PartialEq)]", "pub(crate) struct EnvironmentCwd {");
  ("src/shimmer.rs", 58, "allow", "#[allow(clippy::disallowed_methods)]", "{");
  ("src/sidebar_chooser/file_list.rs", 22, "derive", "#[derive(Default)]", "pub(crate) struct Directory {");
  ("src/sidebar_chooser.rs", 55, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum ChooserAction {");
  ("src/sidebar_chooser.rs", 63, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum NewChatState {");
  ("src/sidebar_chooser.rs", 170, "derive", "#[derive(Default)]", "pub(crate) enum Discovery {");
  ("src/sidebar_chooser.rs", 172, "default", "#[default]", "Idle,");
  ("src/sidebar_chooser.rs", 215, "derive", "#[derive(Clone, Debug, Eq, Hash, PartialEq)]", "pub(crate) enum FileRow {");
  ("src/sidebar_chooser.rs", 229, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct ChatTabs<'a> {");
  ("src/sidebar_chooser.rs", 379, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) struct ChooserScroll {");
  ("src/sidebar_chooser.rs", 386, "derive", "#[derive(Default)]", "struct ChoiceRows {");
  ("src/sidebar_file.rs", 8, "cfg", "#[cfg(target_os = \"linux\")]", "mod linux;");
  ("src/sidebar_file.rs", 10, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) use linux::CHOOSER_TIMEOUT;");
  ("src/sidebar_file.rs", 12, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) use linux::perform;");
  ("src/sidebar_file.rs", 17, "cfg", "#[cfg(windows)]", "mod windows;");
  ("src/sidebar_file.rs", 20, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum Viewer {");
  ("src/sidebar_file.rs", 25, "cfg", "#[cfg(windows)]", "SidebarOnly,");
  ("src/sidebar_file.rs", 29, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) struct LocalFile {");
  ("src/sidebar_file.rs", 31, "cfg", "#[cfg(unix)]", "identity: (u64, u64, i64, i64),");
  ("src/sidebar_file.rs", 33, "cfg", "#[cfg(windows)]", "identity: (u32, u64, u64, u64),");
  ("src/sidebar_file.rs", 38, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum Action {");
  ("src/sidebar_file.rs", 87, "cfg", "#[cfg(unix)]", "{");
  ("src/sidebar_file.rs", 96, "cfg", "#[cfg(not(unix))]", "Self::inspect(path).await");
  ("src/sidebar_file.rs", 103, "cfg", "#[cfg(windows)]", "Some(Viewer::SidebarOnly) => None,");
  ("src/sidebar_file.rs", 131, "cfg", "#[cfg(not(windows))]", "pub(crate) async fn inspect(path: &PathUri) -> Option<Self> {");
  ("src/sidebar_file.rs", 138, "cfg", "#[cfg(not(windows))]", "pub(crate) fn from_metadata(path: &Path, metadata: &std::fs::Metadata) -> Option<Self> {");
  ("src/sidebar_file.rs", 146, "cfg", "#[cfg(not(windows))]", "pub(crate) fn from_cap_metadata(path: &Path, metadata: &cap_std::fs::Metadata) -> Option<Self> {");
  ("src/sidebar_file.rs", 171, "cfg", "#[cfg(unix)]", "use cap_std::fs::MetadataExt;");
  ("src/sidebar_file.rs", 173, "cfg", "#[cfg(unix)]", "if metadata.mode() & 0o111 != 0 {");
  ("src/sidebar_file.rs", 181, "cfg", "#[cfg(unix)]", "identity: (");
  ("src/sidebar_file.rs", 204, "cfg", "#[cfg(target_os = \"macos\")]", "pub(crate) fn perform(");
  ("src/sidebar_file.rs", 221, "cfg", "#[cfg(target_os = \"macos\")]", "fn open_command(");
  ("src/sidebar_file.rs", 327, "cfg", "#[cfg(not(any(target_os = \"macos\", target_os = \"linux\", windows)))]", "pub(crate) fn perform(");
  ("src/sidebar_file.rs", 338, "cfg", "#[cfg(target_os = \"macos\")]", "fn installed_viewer(app: &Path) -> bool {");
  ("src/sidebar_image.rs", 28, "derive", "#[derive(Debug)]", "pub(crate) enum DocumentContent {");
  ("src/sidebar_tab_strip.rs", 13, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum SidebarTab {");
  ("src/sidebar_tab_strip.rs", 26, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(crate) enum TabState {");
  ("src/sidebar_tab_strip.rs", 33, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct TabStrip<'a, Id> {");
  ("src/sidebar_tab_strip.rs", 39, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum TabTarget<Id> {");
  ("src/slash_command.rs", 8, "derive", "#[derive( Debug, Clone, Copy, PartialEq, Eq, Hash, EnumString, EnumIter, AsRefStr, IntoStaticStr, )]", "pub enum SlashCommand {");
  ("src/slash_command.rs", 11, "strum", "#[strum(serialize_all = \"kebab-case\")]", "pub enum SlashCommand {");
  ("src/slash_command.rs", 22, "strum", "#[strum(serialize = \"setup-default-sandbox\")]", "ElevateSandbox,");
  ("src/slash_command.rs", 25, "strum", "#[strum(to_string = \"approve\")]", "AutoReview,");
  ("src/slash_command.rs", 60, "strum", "#[strum(to_string = \"rc\", serialize = \"remote\")]", "Rc,");
  ("src/slash_command.rs", 64, "strum", "#[strum(to_string = \"pwd\", serialize = \"cwd\")]", "Pwd,");
  ("src/slash_command.rs", 71, "strum", "#[strum(to_string = \"pets\", serialize = \"pet\")]", "Pets,");
  ("src/slash_command.rs", 82, "strum", "#[strum(to_string = \"stop\", serialize = \"clean\")]", "Stop,");
  ("src/slash_command.rs", 86, "strum", "#[strum(serialize = \"subagents\")]", "MultiAgents,");
  ("src/slash_command.rs", 89, "strum", "#[strum(serialize = \"debug-m-drop\")]", "MemoryDrop,");
  ("src/slash_command.rs", 91, "strum", "#[strum(serialize = \"debug-m-update\")]", "MemoryUpdate,");
  ("src/startup_draft.rs", 50, "path", "#[path = \"startup_draft_layout.rs\"]", "mod layout;");
  ("src/startup_draft.rs", 53, "path", "#[path = \"startup_draft_handoff.rs\"]", "mod handoff;");
  ("src/startup_draft.rs", 56, "path", "#[path = \"startup_draft_input.rs\"]", "mod input;");
  ("src/startup_draft.rs", 73, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum StartupDraftInitialScreen {");
  ("src/startup_draft.rs", 81, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(crate) enum StartupDraftSessionAction {");
  ("src/startup_draft.rs", 91, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) struct StartupCancelled;");
  ("src/startup_draft.rs", 92, "error", "#[error(\"startup cancelled\")]", "pub(crate) struct StartupCancelled;");
  ("src/startup_hooks_review.rs", 46, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum StartupHooksReviewSelection {");
  ("src/startup_hooks_review.rs", 240, "allow", "#[allow(clippy::disallowed_methods)]", "fn selection_view_params(");
  ("src/startup_orchestration.rs", 113, "cfg", "#[cfg(windows)]", "let elevated_warning = if explicit_remote_endpoint.is_none()");
  ("src/startup_orchestration.rs", 123, "cfg", "#[cfg(not(windows))]", "let elevated_warning: Option<&str> = None;");
  ("src/startup_orchestration.rs", 152, "allow", "#[allow(clippy::print_stderr)]", "Err(e) => {");
  ("src/startup_orchestration.rs", 170, "allow", "#[allow(clippy::print_stderr)]", "let codex_home = match find_codex_home() {");
  ("src/startup_orchestration.rs", 826, "cfg", "#[cfg(windows)]", "Err(err) if err.is::<codex_app_server_daemon::DetachedLaunchRestricted>() => {");
  ("src/startup_orchestration.rs", 924, "cfg", "#[cfg(target_os = \"macos\")]", "let local_runtime_paths = local_runtime_paths.with_allowed_symlinked_codex_home(");
  ("src/startup_orchestration.rs", 952, "allow", "#[allow(clippy::print_stderr)]", "{");
  ("src/startup_orchestration.rs", 962, "allow", "#[allow(clippy::print_stderr)]", "{");
  ("src/startup_orchestration.rs", 1098, "allow", "#[allow(clippy::print_stderr)]", "{");
  ("src/startup_orchestration.rs", 1116, "allow", "#[allow(clippy::print_stderr)]", "if let Err(err) = startup_draft");
  ("src/startup_orchestration.rs", 1146, "cfg", "#[cfg(unix)]", "{");
  ("src/startup_recovery.rs", 17, "derive", "#[derive(Default)]", "struct StartupRecovery {");
  ("src/status/account.rs", 1, "derive", "#[derive(Debug, Clone, PartialEq, Eq)]", "pub(crate) enum StatusAccountDisplay {");
  ("src/status/card.rs", 55, "derive", "#[derive(Debug, Clone)]", "struct StatusContextWindowData {");
  ("src/status/card.rs", 62, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct StatusTokenUsageData {");
  ("src/status/card.rs", 70, "derive", "#[derive(Debug)]", "struct StatusRateLimitState {");
  ("src/status/card.rs", 123, "expect", "#[expect(clippy::expect_used)]", "let mut state = self");
  ("src/status/card.rs", 142, "derive", "#[derive(Debug)]", "pub(crate) struct StatusReport {");
  ("src/status/card.rs", 163, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn new_status_output(");
  ("src/status/card.rs", 199, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn new_status_output_with_rate_limits(");
  ("src/status/card.rs", 249, "allow", "#[allow(clippy::too_many_arguments)]", "pub(crate) fn new(");
  ("src/status/card.rs", 747, "expect", "#[expect(clippy::expect_used)]", "let rate_limit_state = self");
  ("src/status/format.rs", 11, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) enum StatusFieldId {");
  ("src/status/format.rs", 20, "derive", "#[derive(Clone)]", "pub(crate) struct StatusField {");
  ("src/status/format.rs", 28, "derive", "#[derive(Clone)]", "pub(super) struct ReportRow {");
  ("src/status/format.rs", 44, "derive", "#[derive(Default)]", "pub(crate) struct StatusTab {");
  ("src/status/format.rs", 50, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct FieldFormatter {");
  ("src/status/rate_limits.rs", 30, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct StatusRateLimitRow {");
  ("src/status/rate_limits.rs", 40, "derive", "#[derive(Debug, Clone)]", "pub(crate) enum StatusRateLimitValue {");
  ("src/status/rate_limits.rs", 57, "derive", "#[derive(Debug, Clone)]", "pub(crate) enum StatusRateLimitData {");
  ("src/status/rate_limits.rs", 73, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct RateLimitWindowDisplay {");
  ("src/status/rate_limits.rs", 109, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct RateLimitSnapshotDisplay {");
  ("src/status/rate_limits.rs", 130, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct CreditsSnapshotDisplay {");
  ("src/status/rate_limits.rs", 141, "derive", "#[derive(Debug, Clone)]", "pub(crate) struct SpendControlLimitSnapshotDisplay {");
  ("src/status/remote_connection.rs", 10, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct RemoteConnectionStatus {");
  ("src/status/remote_connection.rs", 18, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct ServerVersionNotice {");
  ("src/status/thread_usage.rs", 45, "derive", "#[derive(Debug, Default)]", "pub(crate) struct StatusThreadUsage {");
  ("src/status/thread_usage.rs", 51, "derive", "#[derive(Debug, Default)]", "struct CardBilling {");
  ("src/status/thread_usage.rs", 64, "expect", "#[expect(clippy::expect_used)]", "let mut billing = self");
  ("src/status/thread_usage.rs", 78, "expect", "#[expect(clippy::expect_used)]", "let billing = self");
  ("src/status/thread_usage.rs", 102, "expect", "#[expect(clippy::expect_used)]", "let billing = self");
  ("src/status/thread_usage.rs", 176, "derive", "#[derive(Clone, Copy)]", "enum BreakdownDimension {");
  ("src/status_indicator_widget/header.rs", 5, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct StatusHeader {");
  ("src/status_indicator_widget/header.rs", 11, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "struct ReasoningLine {");
  ("src/status_indicator_widget/timer.rs", 7, "derive", "#[derive(Debug)]", "pub(crate) struct StatusTimer {");
  ("src/status_indicator_widget.rs", 46, "path", "#[path = \"summary_shimmer.rs\"]", "mod summary_shimmer;");
  ("src/status_indicator_widget.rs", 54, "derive", "#[derive(Clone, Debug)]", "struct HeaderSample {");
  ("src/status_indicator_widget.rs", 61, "derive", "#[derive(Debug, Clone, Copy, PartialEq, Eq)]", "pub(crate) enum StatusDetailsCapitalization {");
  ("src/status_indicator_widget.rs", 68, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct StatusIndicatorWidget {");
  ("src/status_indicator_widget.rs", 291, "derive", "#[derive(Clone, Copy)]", "pub(crate) struct StatusIndicator<'a> {");
  ("src/statusline_metrics.rs", 9, "derive", "#[derive(Default)]", "pub(crate) struct StatuslineMetrics {");
  ("src/statusline_provider/descriptor.rs", 12, "derive", "#[derive(Clone, Debug, PartialEq, Eq)]", "pub(crate) struct StatuslineProvider {");
  ("src/statusline_provider/discovery.rs", 23, "derive", "#[derive(Debug)]", "pub(crate) enum DiscoveryUpdate {");
  ("src/statusline_provider/inventory.rs", 28, "derive", "#[derive(Debug, PartialEq)]", "pub(super) struct StatuslineServer {");
  ("src/statusline_provider/inventory.rs", 76, "derive", "#[derive(Deserialize)]", "struct InventoryPage {");
  ("src/statusline_provider/inventory.rs", 77, "serde", "#[serde(rename_all = \"camelCase\")]", "struct InventoryPage {");
  ("src/statusline_provider.rs", 30, "derive", "#[derive(Debug, thiserror::Error)]", "pub(crate) enum ProviderLookupError {");
  ("src/statusline_provider.rs", 32, "error", "#[error(\"statusline provider lookup timed out after 5 seconds\")]", "TimedOut,");
  ("src/statusline_provider.rs", 34, "error", "#[error(transparent)]", "Request(#[from] color_eyre::Report),");
  ("src/statusline_provider.rs", 35, "from", "#[from]", "}");
  ("src/statusline_provider.rs", 38, "derive", "#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]", "pub(crate) struct McpServerName(String);");
  ("src/statusline_provider.rs", 53, "derive", "#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]", "pub(crate) struct McpToolName(String);");
  ("src/statusline_provider.rs", 69, "derive", "#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]", "pub(crate) struct ProviderId {");
  ("src/streaming/chunking.rs", 118, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) enum ChunkingMode {");
  ("src/streaming/chunking.rs", 121, "default", "#[default]", "Smooth,");
  ("src/streaming/chunking.rs", 128, "derive", "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]", "pub(crate) struct QueueSnapshot {");
  ("src/streaming/chunking.rs", 136, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum DrainPlan {");
  ("src/streaming/chunking.rs", 145, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) struct ChunkingDecision {");
  ("src/streaming/chunking.rs", 156, "derive", "#[derive(Debug, Default)]", "pub(crate) struct AdaptiveChunkingPolicy {");
  ("src/streaming/commit_tick.rs", 30, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(crate) enum CommitTickScope {");
  ("src/streaming/controller.rs", 257, "inline", "#[inline]", "fn is_idle(&self) -> bool {");
  ("src/streaming/controller.rs", 262, "inline", "#[inline]", "fn queued_lines(&self) -> usize {");
  ("src/streaming/controller.rs", 267, "inline", "#[inline]", "fn oldest_queued_age(&self, now: Instant) -> Option<Duration> {");
  ("src/streaming/controller.rs", 279, "inline", "#[inline]", "fn current_tail_lines(&self) -> Vec<HyperlinkLine> {");
  ("src/streaming/controller.rs", 288, "inline", "#[inline]", "fn has_tail(&self) -> bool {");
  ("src/streaming/controller.rs", 677, "inline", "#[inline]", "pub(crate) fn queued_lines(&self) -> usize {");
  ("src/streaming/controller.rs", 686, "inline", "#[inline]", "pub(crate) fn current_tail_lines(&self) -> Vec<HyperlinkLine> {");
  ("src/streaming/controller.rs", 693, "inline", "#[inline]", "pub(crate) fn tail_starts_stream(&self) -> bool {");
  ("src/streaming/controller.rs", 698, "inline", "#[inline]", "pub(crate) fn has_live_tail(&self) -> bool {");
  ("src/streaming/controller.rs", 770, "derive", "#[derive(Debug)]", "pub(crate) struct FinalizedPlan {");
  ("src/streaming/controller.rs", 856, "inline", "#[inline]", "pub(crate) fn queued_lines(&self) -> usize {");
  ("src/streaming/controller.rs", 861, "inline", "#[inline]", "pub(crate) fn has_live_tail(&self) -> bool {");
  ("src/streaming/controller.rs", 866, "inline", "#[inline]", "pub(crate) fn current_tail_lines(&self) -> Vec<HyperlinkLine> {");
  ("src/streaming/controller.rs", 871, "inline", "#[inline]", "pub(crate) fn tail_starts_stream(&self) -> bool {");
  ("src/streaming/prose_preview.rs", 25, "derive", "#[derive(Default)]", "pub(super) struct ProsePreview {");
  ("src/streaming/prose_preview.rs", 130, "derive", "#[derive(Default)]", "struct LinkPreview {");
  ("src/streaming/table_holdback.rs", 23, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "pub(super) enum TableHoldbackState {");
  ("src/streaming/table_holdback.rs", 39, "derive", "#[derive(Clone, Copy)]", "struct PreviousLineState {");
  ("src/style/contrast.rs", 25, "derive", "#[derive(Clone, Copy, Eq, Hash, PartialEq)]", "struct ForegroundKey {");
  ("src/style/contrast.rs", 85, "derive", "#[derive(Clone, Copy, Eq, Hash, PartialEq)]", "enum Contrast {");
  ("src/style.rs", 54, "derive", "#[derive(Clone, Copy)]", "pub(crate) enum StatusTone {");
  ("src/style.rs", 272, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "pub(crate) fn user_message_accent_color() -> Color {");
  ("src/style.rs", 277, "allow", "#[allow(dead_code, reason = \"Used by later layers of the TUI refresh stack.\")]", "fn user_message_accent_color_for(");
  ("src/style.rs", 377, "allow", "#[allow(clippy::disallowed_methods)]", "pub fn user_message_bg(terminal_bg: (u8, u8, u8)) -> Color {");
  ("src/style.rs", 395, "allow", "#[allow(clippy::disallowed_methods)]", "pub fn proposed_plan_bg(terminal_bg: (u8, u8, u8)) -> Color {");
  ("src/system_motion.rs", 22, "cfg", "#[cfg(target_os = \"macos\")]", "async fn detect() -> Option<MotionMode> {");
  ("src/system_motion.rs", 32, "cfg", "#[cfg(windows)]", "async fn detect() -> Option<MotionMode> {");
  ("src/system_motion.rs", 50, "cfg", "#[cfg(target_os = \"linux\")]", "async fn detect() -> Option<MotionMode> {");
  ("src/system_motion.rs", 80, "cfg", "#[cfg(not(any(target_os = \"macos\", target_os = \"linux\", windows)))]", "async fn detect() -> Option<MotionMode> {");
  ("src/system_sleep/linux.rs", 24, "derive", "#[derive(Default, Debug)]", "struct State {");
  ("src/system_sleep/linux.rs", 33, "derive", "#[derive(Default, Debug)]", "struct Shared {");
  ("src/system_sleep/linux.rs", 40, "derive", "#[derive(Clone, Debug, Default)]", "pub(crate) struct Control(Arc<Shared>);");
  ("src/system_sleep/macos.rs", 25, "link", "#[link(name = \"SystemConfiguration\", kind = \"framework\")]", "unsafe extern \"C\" {");
  ("src/system_sleep/macos.rs", 30, "repr", "#[repr(C)]", "struct Timebase {");
  ("src/system_sleep.rs", 11, "derive", "#[derive(Clone, Debug)]", "pub(crate) struct SystemSleepSender {");
  ("src/system_sleep.rs", 14, "cfg", "#[cfg(target_os = \"linux\")]", "pub(crate) linux: linux::Control,");
  ("src/system_sleep.rs", 18, "derive", "#[derive(Debug)]", "struct SleepState {");
  ("src/system_sleep.rs", 22, "cfg", "#[cfg(target_os = \"macos\")]", "started: Option<Instant>,");
  ("src/system_sleep.rs", 32, "cfg", "#[cfg(target_os = \"macos\")]", "started: None,");
  ("src/system_sleep.rs", 35, "cfg", "#[cfg(target_os = \"linux\")]", "linux: linux::Control::default(),");
  ("src/system_sleep.rs", 59, "cfg", "#[cfg(target_os = \"macos\")]", "{");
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

(* #[path = ".."] module redirects, in source order. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* thiserror Display formats, in source order; the last
   is #[error(transparent)], which forwards the inner
   error's Display unchanged. *)
let error_formats =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "error" then None
      else
        match A.classify attr with
        | A.Error_format fmt -> Some fmt
        | _ -> None)
    embodied_entries

(* cfg_attr gates: (condition, applied attribute).  The
   single gate in this chunk applies allow(dead_code)
   under not(test) to the resume-picker timestamp parser
   (test builds read it). *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

(* #[serial] test fns: the four pet image-protocol tests
   serial_test runs one at a time because they mutate
   process environment / terminal state. *)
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

(* clap(flatten) fields in this chunk: the two Cli
   wrappers in main.rs (config overrides and the inner
   Cli), completing the clap head. *)
let clap_flatten_fields =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head = "clap"
         && (match A.classify attr with
             | A.Clap_directives ds -> List.mem "flatten" ds
             | _ -> false)
      then Some (B.field_name target)
      else None)
    embodied_entries

(* strum: SlashCommand serialize_all = "kebab-case"
   supplies the canonical id of variants with no explicit
   to_string; the explicit to_string ids and serialize
   aliases below override / extend it, exactly as pinned
   in codex_slash. *)
let strum_serialize_all =
  List.concat_map
    (fun (_, _, head, attr, _) ->
      if head <> "strum" then []
      else B.directive_values attr "serialize_all")
    embodied_entries

let strum_canonical_ids =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "strum" then None
      else
        match B.directive_values attr "to_string" with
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
          (B.directive_values attr "serialize"))
    embodied_entries

(* serde rename pairs (field -> wire name), in source
   order, and the directive census over the split
   directive lists. *)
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

(* Crate-root inner attributes and platform link/repr
   directives: recursion_limit values, deny lint lists,
   repr layouts, linked macOS frameworks, and the
   must_use message on the reactive Task handle. *)
let recursion_limits =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "recursion_limit" then None
      else
        match A.classify attr with
        | A.Recursion_limit value -> Some value
        | _ -> None)
    embodied_entries

let deny_lints =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "deny" then None
      else
        match A.classify attr with
        | A.Deny_lint lint -> Some lint
        | _ -> None)
    embodied_entries

let repr_directives =
  List.concat_map
    (fun (_, _, head, attr, _) ->
      if head <> "repr" then []
      else
        match A.classify attr with
        | A.Repr_directives ds -> ds
        | _ -> [])
    embodied_entries

let link_frameworks =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "link" then None
      else
        match A.classify attr with
        | A.Link_directives ds ->
            List.find_map
              (fun directive ->
                let directive = A.trim directive in
                if A.starts_with "name =" directive then
                  Some
                    (A.unquote
                       (A.trim
                          (String.sub directive 6
                             (String.length directive - 6))))
                else None)
              ds
        | _ -> None)
    embodied_entries

let must_use_messages =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "must_use" then None
      else
        match A.classify attr with
        | A.Must_use message -> message
        | _ -> None)
    embodied_entries

(* Inline hints: plain #[inline] versus #[inline(never)]
   (the never-hinted fns are the cold markdown/render
   paths upstream keeps out of callers). *)
let count_inline_hint hint =
  List.length
    (List.filter
       (fun (_, _, head, attr, _) ->
         head = "inline"
         && (match A.classify attr with
             | A.Inline_hint value -> value = hint
             | _ -> false))
       embodied_entries)

let attribute_history_cell_system_sleep_pin =
  List.length embodied_entries = 700
  && count_head "derive" = 340 && count_head "cfg" = 205 && count_head "allow" = 36 && count_head "inline" = 29 && count_head "serde" = 25 && count_head "error" = 12 && count_head "path" = 11 && count_head "strum" = 10 && count_head "default" = 8 && count_head "expect" = 7 && count_head "serial" = 4 && count_head "recursion_limit" = 2 && count_head "deny" = 2 && count_head "clap" = 2 && count_head "repr" = 2 && count_head "link" = 2 && count_head "must_use" = 1 && count_head "cfg_attr" = 1 && count_head "from" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && A.classify "#![recursion_limit = \"256\"]"
     = A.Recursion_limit "256"
  && A.classify "#![deny(clippy::disallowed_methods)]"
     = A.Deny_lint "clippy::disallowed_methods"
  && A.classify "#[repr(C)]" = A.Repr_directives [ "C" ]
  && A.classify
       "#[link(name = \"CoreGraphics\", kind = \"framework\")]"
     = A.Link_directives
         [ "name = \"CoreGraphics\""; "kind = \"framework\"" ]
  && A.classify "#[inline(never)]"
     = A.Inline_hint (Some "never")
  && A.classify "#[error(transparent)]"
     = A.Error_format "transparent"
  && embodied_default_variants = [ "AfterMultiline"; "Unchanged"; "Project"; "Idle"; "Hidden"; "Idle"; "Idle"; "Smooth" ]
  && path_redirects = [ "shimmer.rs"; "multi_agents_history.rs"; "directory_trust.rs"; "live_call.rs"; "highlight_streaming.rs"; "resume_picker_transcript_preview.rs"; "screen_reader_windows.rs"; "startup_draft_layout.rs"; "startup_draft_handoff.rs"; "startup_draft_input.rs"; "summary_shimmer.rs" ]
  && error_formats = [ "failed to connect to IDE context provider: {0}"; "failed to request IDE context: {0}"; "failed to read IDE context: {0}"; "invalid IDE context response: {0}"; "IDE context response exceeded maximum size"; "IDE context request failed"; "IDE context is not supported on this platform"; "Multiple sessions match '{name}' (including {first_id} and {second_id}); use a session UUID to disambiguate."; "Cannot verify a unique session label across server pages; matching session UUID: {0}. Use it only if this is the session you want."; "startup cancelled"; "statusline provider lookup timed out after 5 seconds"; "transparent" ]
  && cfg_attr_gates = [ ("not(test)", "allow(dead_code)") ]
  && serial_test_fns = [ "kitty_png_transmission_encodes_inline_data"; "tmux_passthrough_wraps_and_escapes_control_sequence"; "explicit_protocol_still_resolves_inside_tmux"; "kitty_file_png_transmission_encodes_local_file_reference" ]
  && clap_flatten_fields = [ "config_overrides"; "inner" ]
  && strum_serialize_all = [ "kebab-case" ]
  && strum_canonical_ids = [ ("AutoReview", "approve"); ("Rc", "rc"); ("Pwd", "pwd"); ("Pets", "pets"); ("Stop", "stop") ]
  && strum_serialize_aliases = [ ("ElevateSandbox", "setup-default-sandbox"); ("Rc", "remote"); ("Pwd", "cwd"); ("Pets", "pet"); ("Stop", "clean"); ("MultiAgents", "subagents"); ("MemoryDrop", "debug-m-drop"); ("MemoryUpdate", "debug-m-update") ]
  && serde_rename_pairs = [ ("revision", "ref"); ("asynchronous", "allowAsync"); ("dist_tags", "dist-tags"); ("display_name", "displayName"); ("spritesheet_path", "spritesheetPath"); ("loop_animation", "loop") ]
  && count_serde_directive "default" = 11
  && count_serde_directive "rename_all" = 6
  && count_serde_directive "deny_unknown_fields" = 5
  && count_serde_directive "rename" = 6
  && count_serde_directive "flatten" = 1
  && count_serde_directive "tag" = 1
  && count_serde_directive "alias" = 1
  && count_serde_directive "deserialize_with" = 1
  && recursion_limits = [ "256"; "256" ]
  && deny_lints
     = [ "clippy::print_stdout, clippy::print_stderr";
         "clippy::disallowed_methods" ]
  && repr_directives = [ "u8"; "C" ]
  && link_frameworks = [ "CoreGraphics"; "SystemConfiguration" ]
  && must_use_messages
     = [ "store the task in the view that should receive its result" ]
  && count_inline_hint None = 21
  && count_inline_hint (Some "never") = 8
