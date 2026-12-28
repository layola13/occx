(* Realtime / voice semantic surface.
   Upstream: chatwidget/realtime.rs (+ realtime/*.rs,
   realtime_navigation.rs) and bottom_pane/voice_strip.rs
   at 52baeae: bounds consts (pending transcript cells 32,
   speech deliveries 16, speakable tokens 990, audio meter
   segments/floor/full-scale, sleep-stop 35s, mic meter
   100ms, speaker hold 500ms, interruption ack 400ms),
   phase/end/origin enums, UI-state structs, fn order,
   phase match arms (transition order), verbatim wording.
   WebRTC/audio transport is app-server/provider track;
   this is the TUI semantic surface only.
   ococ reuse: mini_live footer/loop at wiring. *)

(* chatwidget/realtime.rs: 2283 lines *)
let chatwidget_realtime_consts = [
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
  ("SLEEP_STOP_TIMEOUT", "Duration::from_secs(/*secs*/ 35)");
  ("MICROPHONE_METER_INTERVAL", "Duration::from_millis(100)");
  ("SPEAKER_ACTIVITY_HOLD", "Duration::from_millis(500)");
  ("INTERRUPTION_ACKNOWLEDGMENT", "Duration::from_millis(400)");
]

let chatwidget_realtime_enums = [
  ("PendingSpeechState", "AwaitingTurn | Queued(u64) | Accepted");
  ("RealtimeConversationPhase", "Starting | Active | Stopping");
  ("RealtimeEnd", "Backend | SystemSleep");
  ("SleepStop", "Rejected | TransportClosed");
  ("StartupRetry", "WaitingForStop | Used");
  ("LiveAttachment", "Pending | Rejected");
]

let chatwidget_realtime_structs = [
  ("PendingRealtimeSpeech", "state: PendingSpeechState; captioned: bool; input_generation: u64; thread_id: ThreadId; turn_id: String; item: ThreadItemPayload");
  ("RealtimeTranscriptRecord", "pub(crate) role: String; pub(crate) text: String; pub(crate) complete: bool; pub(crate) before_turn_id: Option<String>");
  ("RealtimeConversationUiState", "startup_retry: StartupRetry; including retry cleanup. call: Option<VoiceCall>; taken_over: bool; stop_submitted: bool; session_lock: Option<session_lock::SessionLock>; #[cfg(target_os = \"linux\")] sleep_session: Option<crate::system_sleep::VoiceSession>; pub(super) phase: RealtimeConversationPhase; recover_late_transcripts: bool; attempt_id: u64; thread_id: Option<ThreadId>; pub(super) handle: Option<RealtimeWebrtcSessionHandle>; pub(super) startup_abort: Option<AbortHandle>; not on stop: Cloud queues the stop behind this attachment. cloud_attachment: Option<AbortHandle>; // Capture at startup:");
]

let chatwidget_realtime_fns = [
  "can_retain_realtime_speech";
  "live_transcript_cells";
  "realtime_delegation_input";
  "is_private_realtime_agent_item";
  "realtime_delegation_display_text";
  "realtime_input_fingerprint";
  "realtime_conversation_is_running";
  "may_receive_realtime_transcripts";
  "has_realtime_handoff";
  "toggle_realtime_conversation";
  "start_realtime_conversation";
  "realtime_stop_submitted";
  "stop_realtime_conversation";
  "on_realtime_webrtc_offer_created";
  "is_starting_realtime_attempt";
  "stopping_realtime_attempt";
  "begin_call_negotiation";
  "begin_cloud_realtime_attachment";
  "finish_cloud_attachment";
  "accept_realtime_call";
  "on_realtime_conversation_started";
  "on_realtime_webrtc_connected";
  "maybe_activate_realtime_conversation";
  "is_current_realtime_attempt";
  "note_realtime_typed_input";
  "invalidate_realtime_voice_input";
  "note_realtime_user_item_started";
  "remember_typed_reasoning_item";
  "remember_realtime_delegated_reasoning_turn";
  "is_realtime_delegated_reasoning_turn";
  "is_realtime_delegated_reasoning_item";
  "should_hide_realtime_delegation";
  "is_realtime_delegated_agent_item";
  "complete_realtime_delegated_agent_item";
  "speak_completed_realtime_delegation";
  "has_pending_realtime_speech";
  "take_undelivered_realtime_speech_for_replay";
  "take_realtime_transcript_cells_for_replay";
  "realtime_transcript_cells_for_replay";
  "restore_realtime_transcript_cells";
  "render_undelivered_realtime_speech";
  "accept_realtime_speech";
  "restore_undelivered_realtime_speech";
  "restore_realtime_speech";
  "restore_all_undelivered_realtime_speech";
  "finish_realtime_turn";
  "remove_waiting_realtime_speech";
  "forget_realtime_turn_origin";
  "on_realtime_transcript_delta";
  "on_realtime_transcript_done";
  "finish_realtime_partial_transcripts";
  "realtime_transcript_history_cell";
  "flush_realtime_transcript_history";
  "take_realtime_transcript_history";
  "realtime_retry_cleanup_pending";
  "observe_realtime_terminal";
  "on_realtime_error";
  "on_realtime_conversation_closed";
  "capture_realtime_session_duration";
  "accept_pending_system_sleep";
  "on_realtime_stop_request_error";
  "waiting_for_sleep_stop";
  "on_realtime_sleep_stop_timeout";
  "on_system_sleep";
  "finish_realtime_session_metrics";
  "reset_realtime_conversation";
]

let chatwidget_realtime_match_arms = []

let chatwidget_realtime_strings = [
  "realtime_navigation.rs";
  "realtime_tests.rs";
  "linux";
  "user";
  "<realtime_delegation>";
  "</realtime_delegation>";
  "<input>";
  "</input>";
  "[ANALYSIS]";
  "[COMMENTARY]";
  "&lt;";
  ")\n        .replace(";
  ", ";
  "Voice conversation is still stopping.";
  "Voice mode is unavailable in side conversations. Return to the main thread first.";
  "Voice requires macOS, an MSVC-based Windows build, or a glibc-based Linux build.";
  "Start a conversation before using voice mode.";
  "codex.voice.session.start";
  "com.openai.codex";
  "voice.lock";
  "Could not locate the local data directory for voice.";
  "Failed to start voice mode: {}";
  "Voice conversation failed: {error}";
  "Failed to restore microphone mute: {error}";
  "Voice connection timed out. Retrying once after cleanup.";
  "Voice conversation failed: {message}";
  "Failed to connect voice mode: {error}";
  "codex.voice.session.connected";
  "Voice conversation started.";
  "Use /voice mute to mute or /voice to stop.";
  "<source>transcript_tail_flush</source>";
  "[FINAL]";
  "Failed to deliver the voice response.";
  "assistant";
  "dropping the oldest deferred voice transcript";
  "requested";
  "transport_closed";
  "error";
  "history_recovery_required";
  "Voice connection closed during startup. Retrying once.";
  "Voice conversation ended: {reason}";
  "failure";
  "success";
  "codex.voice.session.ended";
  "outcome";
  "end_reason";
  "system_sleep";
  "codex.voice.session.duration";
]

(* chatwidget/realtime_navigation.rs: 60 lines *)
let chatwidget_realtime_navigation_consts = []

let chatwidget_realtime_navigation_enums = []

let chatwidget_realtime_navigation_structs = []

let chatwidget_realtime_navigation_fns = [
  "add_realtime_error";
  "park_voice";
  "prepare_background_voice_replay";
  "resume_background_voice";
]

let chatwidget_realtime_navigation_match_arms = []

let chatwidget_realtime_navigation_strings = []

(* bottom_pane/voice_strip.rs: 203 lines *)
let bottom_pane_voice_strip_consts = []

let bottom_pane_voice_strip_enums = [
  ("VoiceStripPhase", "Connecting | Active");
]

let bottom_pane_voice_strip_structs = [
  ("VoiceStripState", "pub(crate) mute_hint: Option<ShortcutHint>; pub(crate) phase: VoiceStripPhase; pub(crate) microphone_live: bool; pub(crate) microphone_muted: bool; pub(crate) microphone_history: Vec<u8>; pub(crate) speaker_history: Vec<u8>; pub(crate) activity: &'static str; pub(crate) animations: bool; pub(crate) progress: bool");
  ("VoiceStrip", "state: VoiceStripState; started_at: Instant; frame_requester: FrameRequester");
]

let bottom_pane_voice_strip_fns = [
  "new";
  "update";
  "desired_height";
  "render";
  "append_voice_history";
]

let bottom_pane_voice_strip_match_arms = []

let bottom_pane_voice_strip_strings = [
  ".red().bold()\n        } else {\n            ";
  ".dark_gray()\n        };\n        let activity = format!(";
  ", self.state.activity).into();\n        let mut status = Line::from(vec![";
  ".dim(), marker, activity]);\n        let mute = self.state.mute_hint.map_or_else(\n            || ";
  ".to_string(),\n            |hint| {\n                format!(\n                    ";
  "unmute";
  "mute  ";
  "voice ";
  "/voice stop";
  "voice";
  " unmute   /voice stop";
  " mute     /voice stop";
  "  mic ";
  "  codex ";
  ", ";
  "][height],\n            style,\n        ));\n    }\n}\n\n#[cfg(test)]\n#[path = ";
]

(* chatwidget/realtime/failure_metrics.rs: 107 lines *)
let rt_failure_metrics_consts = []

let rt_failure_metrics_enums = [
  ("RealtimeFailureCause", "AppServerDisconnect | AppServerRequest | AudioControls | AudioDevices | AudioSession | Backend | ConnectionUnknown | HelperStartup | NegotiationTimedOut | LocalRequest | RuntimeInitialization | Shutdown | SpeechDelivery | Transport | TransportClosed | UnknownClose | VoiceInUse");
]

let rt_failure_metrics_fns = [
  "from_close";
  "as_str";
  "from";
  "record_realtime_failure";
]

let rt_failure_metrics_strings = [
  "transport_closed";
  "error";
  "app_server_disconnect";
  "app_server_request";
  "audio_controls";
  "audio_devices";
  "audio_session";
  "backend";
  "connection_unknown";
  "helper_startup";
  "negotiation_timed_out";
  "local_request";
  "runtime_initialization";
  "shutdown";
  "speech_delivery";
  "transport";
  "unknown_close";
  "voice_in_use";
  "inactive";
  "starting";
  "active";
  "stopping";
  "codex.voice.session.failure";
  "cause";
  "phase";
]

(* chatwidget/realtime/recording_controls.rs: 319 lines *)
let rt_recording_controls_consts = []

let rt_recording_controls_enums = []

let rt_recording_controls_fns = [
  "toggle_realtime_microphone";
  "realtime_microphone_shortcut_available";
  "realtime_microphone_is_listening";
  "release_realtime_speaker";
  "suppress_active_realtime_speaker";
  "suppress_realtime_speaker";
  "resume_realtime_speaker_for";
  "refresh_realtime_microphone_level";
  "refresh_realtime_audio_meters";
  "update_realtime_footer";
  "audio_meter_intensity";
  "audio_meter_level";
]

let rt_recording_controls_strings = [
  "Voice conversation failed: {error}";
  "Failed to update microphone: {error}";
  "Start voice mode before muting the microphone.";
  "assistant";
  "connecting";
  "muted";
  "heard";
  "speaking";
  "listening";
]

(* chatwidget/realtime/session_lock.rs: 130 lines *)
let rt_session_lock_consts = []

let rt_session_lock_enums = [
  ("State", "Initializing | Ready | Stopped(&'static str) | TakenOver");
]

let rt_session_lock_fns = [
  "is_ready";
  "observe";
  "start_media";
  "drop";
  "stop_if_session_locked";
]

let rt_session_lock_strings = [
  "Voice stopped because call monitoring failed.";
  "Voice stopped because your session locked.";
  "session lock observer failed";
  "Voice conversation stopped because session lock monitoring failed.";
  "Voice ended because you started voice in another terminal.";
]

(* chatwidget/realtime/transcript_replay.rs: 57 lines *)
let rt_transcript_replay_consts = []

let rt_transcript_replay_enums = []

let rt_transcript_replay_fns = [
  "anchor_realtime_transcripts_before_turn";
  "queue_realtime_transcripts_for_replay";
  "restore_realtime_transcripts_before_turn";
  "finish_realtime_transcript_replay";
]

let rt_transcript_replay_strings = []

