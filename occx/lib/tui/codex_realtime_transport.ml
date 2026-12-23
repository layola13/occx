(* Realtime WebRTC / audio transport semantic surface.
   Upstream: chatwidget/realtime.rs (2,283 lines, module doc:
   "TUI orchestration for an app-server-signaled, locally
   owned WebRTC voice session. Completed captions and both
   speakers' partials stay bounded across widget replacement.
   Interleaved speakers retain separate displays so settled
   caption text never reanimates. Speech recovery suppresses
   stale queued answers while preserving unspoken text
   fallbacks. The first terminal notification or OS suspend
   fixes the active session's outcome at ingress, before
   queued presentation or a reconnect can reorder them.")
   + chatwidget/realtime/{failure_metrics,recording_controls,
   session_lock,transcript_replay}.rs + bottom_pane/
   voice_strip.rs; transport crate surface
   codex-realtime-webrtc (session.rs handle API, protocol.rs
   SDP/frame codec, client.rs helper process, voice_call.rs
   lock) named where the TUI drives it. Actual WebRTC/media
   IO is that crate's track; here the TUI-side decisions,
   order and wording, 1:1.
   Surface/consts/enums: codex_realtime_voice.
   ococ reuse: mini_live footer/loop + ai_speech shape at
   wiring; voice semantics/wording are codex surface,
   new-written per lion criterion. No dune dep (CONTRACT
   section 6). No network/audio exercised (hard rule). *)

(* bounds verbatim *)
let max_transcript_bytes = 1024
let max_pending_transcript_cells = 32
let max_replay_transcript_cells = max_pending_transcript_cells + 2
let max_pending_speech_deliveries = 16
let max_retained_delegated_reasoning_turns = 16
let max_pending_speech_item_bytes = 64 * 1024
let max_pending_speech_turn_id_bytes = 512
(* leave room for Core's optional backend prefix within its
   1,000-token speech limit *)
let max_speakable_final_tokens = 990
let audio_meter_segments = 5
let audio_meter_noise_floor = 512
let audio_meter_full_scale = 8192
let max_realtime_audio_meter_frames = 12
(* allow core's 30-second hangup deadline to report recovery
   before releasing the UI *)
let sleep_stop_timeout_secs = 35
let microphone_meter_interval_ms = 100
let speaker_activity_hold_ms = 500
let interruption_acknowledgment_ms = 400

type phase = Inactive | Starting | Active | Stopping
type realtime_end = End_pending | End_backend | End_system_sleep
type startup_retry = Retry_available | Retry_waiting_for_stop | Retry_used
type live_attachment = Attach_pending | Attach_rejected
type pending_speech_state = Awaiting_turn | Queued of int | Accepted

type session = {
  mutable phase : phase;
  mutable attempt_id : int;
  mutable thread_id : string option;
  mutable is_cloud_call : bool;
  mutable recover_late_transcripts : bool;
  mutable backend_started : bool;
  mutable webrtc_connected : bool;
  mutable microphone_muted : bool;
  mutable stop_submitted : bool;
  mutable startup_retry : startup_retry;
  mutable live_attachment : live_attachment option;
  mutable has_handle : bool;
  mutable has_startup_abort : bool;
  mutable has_cloud_attachment : bool;
  mutable taken_over : bool;
  mutable latest_input_was_voice : bool;
  mutable input_generation : int;
  mutable pending_typed_input : string option;
}

let new_session () =
  { phase = Inactive; attempt_id = 0; thread_id = None;
    is_cloud_call = false; recover_late_transcripts = false;
    backend_started = false; webrtc_connected = false;
    microphone_muted = false; stop_submitted = false;
    startup_retry = Retry_available; live_attachment = None;
    has_handle = false; has_startup_abort = false;
    has_cloud_attachment = false; taken_over = false;
    latest_input_was_voice = false; input_generation = 0;
    pending_typed_input = None }

(* attempt/delivery ids: AtomicU64 starting at 1, Relaxed *)
let next_attempt_id = ref 1
let next_speech_delivery_id = ref 1

let fresh_attempt_id () =
  let id = !next_attempt_id in
  incr next_attempt_id;
  id

let fresh_delivery_id () =
  let id = !next_speech_delivery_id in
  incr next_speech_delivery_id;
  id

let is_running s = s.phase <> Inactive

let may_receive_transcripts s =
  s.phase <> Inactive || s.recover_late_transcripts

(* toggle_realtime_conversation decision order verbatim:
   Stopping -> retry=Used + info; running -> stop;
   misalignment -> precaution; side conversation -> error;
   parent-owned input -> error; unsupported platform ->
   error; no thread -> error; else telemetry
   codex.voice.session.start + start(is_cloud = pending
   cloud turn settings present). *)
type toggle_decision =
  | Toggle_info_still_stopping
  | Toggle_stop
  | Toggle_misalignment_precaution
  | Toggle_error of string
  | Toggle_start of { thread_id : string; is_cloud_call : bool }

let parent_owned_input_message = "PARENT_OWNED_INPUT_MESSAGE"

let toggle s ~misalignment ~side_conversation ~blocks_direct_input
    ~supported ~thread_id ~pending_cloud =
  if s.phase = Stopping then begin
    s.startup_retry <- Retry_used;
    Toggle_info_still_stopping (* "Voice conversation is still stopping." *)
  end
  else if s.phase <> Inactive then Toggle_stop
  else if misalignment then Toggle_misalignment_precaution
  else if side_conversation then
    Toggle_error
      "Voice mode is unavailable in side conversations. Return to the main thread first."
  else if blocks_direct_input then Toggle_error parent_owned_input_message
  else if not supported then
    Toggle_error
      "Voice requires macOS, an MSVC-based Windows build, or a glibc-based Linux build."
  else
    match thread_id with
    | None -> Toggle_error "Start a conversation before using voice mode."
    | Some tid -> Toggle_start { thread_id = tid; is_cloud_call = pending_cloud }

(* start_realtime_conversation order: audio settings gate;
   lock path runtime_dir or data_local_dir +
   com.openai.codex/voice.lock (else error "Could not locate
   the local data directory for voice."); VoiceCall::new
   get-or-insert; is_cloud_call set; recover_late=false;
   attempt_id=fresh; thread_id; phase=Starting; footer;
   Linux sleep session; SessionLock::observe get-or-insert;
   AudioDeviceSelection{microphone,speaker,channel};
   session_lock.start_media(async: RealtimeWebrtcSession::
   start -> offer or RealtimeWebrtcStartupFailure{cause:
   ConnectionError or Failed, message} -> AppEvent::
   RealtimeWebrtcOfferCreated{thread_id,attempt_id,result});
   startup_abort stored; request_redraw. *)
type start_step =
  | Start_audio_settings
  | Start_voice_lock of string (* com.openai.codex/voice.lock *)
  | Start_phase_starting
  | Start_sleep_session_linux
  | Start_session_lock_observe
  | Start_media_async_offer
  | Start_request_redraw

let start_steps =
  [ Start_audio_settings;
    Start_voice_lock "com.openai.codex/voice.lock";
    Start_phase_starting; Start_sleep_session_linux;
    Start_session_lock_observe; Start_media_async_offer;
    Start_request_redraw ]

let begin_start s thread_id is_cloud_call =
  s.is_cloud_call <- is_cloud_call;
  s.recover_late_transcripts <- false;
  s.attempt_id <- fresh_attempt_id ();
  s.thread_id <- Some thread_id;
  s.phase <- Starting;
  s.attempt_id

(* on_realtime_webrtc_offer_created: stale attempt (phase
   <> Starting or attempt mismatch) closes the offer handle
   and returns; startup error -> on_realtime_error "Failed
   to start voice mode: {message}"; muted-restore failure
   closes handle, message from stored take_error "Voice
   conversation failed: {error}" else "Failed to restore
   microphone mute: {error}" (AudioControls); success:
   handle stored, footer+title, meter frame in 100ms,
   submit RealtimeConversationStart{thread_id,attempt_id,
   offer_sdp} or failure LocalRequest + reset. *)
type offer_decision =
  | Offer_stale_close_handle
  | Offer_start_failed of string
  | Offer_mute_restore_failed of string
  | Offer_submit_start
  | Offer_submit_failed_reset

let offer_created s ~attempt_id ~result_ok ~error_message ~mute_restore_ok
    ~stored_error ~submit_ok =
  if s.phase <> Starting || s.attempt_id <> attempt_id then
    Offer_stale_close_handle
  else if not result_ok then
    Offer_start_failed ("Failed to start voice mode: " ^ error_message)
  else if s.microphone_muted && not mute_restore_ok then
    Offer_mute_restore_failed
      (match stored_error with
       | Some e -> "Voice conversation failed: " ^ e
       | None -> "Failed to restore microphone mute: " ^ error_message)
  else begin
    s.has_handle <- true;
    if submit_ok then Offer_submit_start else Offer_submit_failed_reset
  end

(* accept_realtime_call: startup_abort cleared; live_
   attachment = Pending iff bootstrap present; no handle or
   no thread -> return; spawn thread apply_answer_sdp /
   apply_answer_sdp_with_bootstrap -> AppEvent::
   RealtimeWebrtcConnected{thread_id,attempt_id,result}. *)
let accept_call s ~has_bootstrap ~has_thread =
  s.has_startup_abort <- false;
  s.live_attachment <- (if has_bootstrap then Some Attach_pending else None);
  s.has_handle && has_thread

(* maybe_activate: only Starting + backend_started +
   webrtc_connected; phase=Active, telemetry
   codex.voice.session.connected, latest_input_was_voice =
   no agent turn running or running delegated may-speak
   turn, typed origin recorded for running turn, footer,
   meter frame 100ms, info "Voice conversation started."
   hint "Use /voice mute to mute or /voice to stop." *)
let maybe_activate s ~agent_turn_running ~running_delegation_may_speak =
  if s.phase <> Starting || not s.backend_started || not s.webrtc_connected
  then None
  else begin
    s.phase <- Active;
    s.latest_input_was_voice <-
      (not agent_turn_running) || running_delegation_may_speak;
    Some
      ( "Voice conversation started.",
        Some "Use /voice mute to mute or /voice to stop." )
  end

let on_backend_started s =
  s.live_attachment <- None;
  if s.phase = Starting then s.backend_started <- true

(* on_realtime_webrtc_connected error path: NegotiationTimedOut
   + retry Available + thread -> close handle, phase=
   Stopping, retry=WaitingForStop, submit stop, info "Voice
   connection timed out. Retrying once after cleanup.";
   else stored error "Voice conversation failed: {message}"
   or "Failed to connect voice mode: {error}". *)
type connected_decision =
  | Connected_stale
  | Connected_retry_once
  | Connected_failed of string
  | Connected_activate

let webrtc_connected s ~attempt_id ~ok ~timed_out ~stored_error ~error_message =
  if s.phase <> Starting || s.attempt_id <> attempt_id then Connected_stale
  else if not ok then begin
    if timed_out && s.startup_retry = Retry_available
       && s.thread_id <> None
    then begin
      s.has_handle <- false;
      s.phase <- Stopping;
      s.startup_retry <- Retry_waiting_for_stop;
      Connected_retry_once
    end
    else
      Connected_failed
        (match stored_error with
         | Some e -> "Voice conversation failed: " ^ e
         | None -> "Failed to connect voice mode: " ^ error_message)
  end
  else begin
    s.webrtc_connected <- true;
    Connected_activate
  end

let retry_once_message =
  "Voice connection timed out. Retrying once after cleanup."

(* stop_realtime_conversation order: session_lock taken;
   retry=Used; stop_submitted re-entry; Inactive/Stopping
   return; accept pending system sleep; capture duration;
   restore undelivered speech; finish partial transcripts;
   startup_abort present -> reset+redraw (no attachment was
   requested); close handle; had_handle/cloud/sleep-backend
   -> phase=Stopping, voice strip cleared, submit
   RealtimeConversationStop (fail -> LocalRequest + reset;
   sleep -> spawn 35s RealtimeSleepStopTimeout); else reset
   + submit stop for returned thread; redraw. *)
type stop_decision =
  | Stop_noop
  | Stop_reset_no_attachment
  | Stop_stopping_submit
  | Stop_stopping_submit_sleep_timeout
  | Stop_reset_and_submit

let stop s ~system_sleep ~submit_ok =
  s.startup_retry <- Retry_used;
  if s.phase = Inactive || s.phase = Stopping then Stop_noop
  else if s.has_startup_abort then begin
    s.phase <- Inactive;
    Stop_reset_no_attachment
  end
  else begin
    let had_handle = s.has_handle in
    s.has_handle <- false;
    if had_handle || s.has_cloud_attachment
       || (system_sleep && s.backend_started)
    then begin
      s.phase <- Stopping;
      if not submit_ok then begin
        s.phase <- Inactive;
        Stop_reset_and_submit
      end
      else if system_sleep then Stop_stopping_submit_sleep_timeout
      else Stop_stopping_submit
    end
    else begin
      s.phase <- Inactive;
      Stop_reset_and_submit
    end
  end

(* realtime_stop_submitted: only in Stopping; rejected live
   attachment + no retry cleanup -> reset; stop_submitted=
   true, backend_started=false; taken_over -> reset; else
   call released unless retry cleanup pending. *)
let stop_submitted s ~retry_cleanup_pending =
  if s.phase = Stopping then begin
    if s.live_attachment = Some Attach_rejected && not retry_cleanup_pending
    then s.phase <- Inactive
    else begin
      s.stop_submitted <- true;
      s.backend_started <- false;
      if s.taken_over then s.phase <- Inactive
    end
  end

let is_starting_attempt s ~thread_id ~attempt_id ~session_lock_ready =
  s.thread_id = Some thread_id && s.attempt_id = attempt_id
  && s.phase = Starting && session_lock_ready

let stopping_attempt s ~thread_id =
  if s.thread_id = Some thread_id && s.phase = Stopping then
    Some s.attempt_id
  else None

let is_current_attempt s ~thread_id ~attempt_id ~input_generation =
  s.phase = Active && s.thread_id = Some thread_id
  && s.attempt_id = attempt_id && s.input_generation = input_generation
  && s.latest_input_was_voice

(* note_realtime_typed_input: invalidate voice input; in
   Active remember pending typed text *)
let note_typed_input s text =
  if s.phase = Active then s.pending_typed_input <- Some text

(* can_retain_realtime_speech bounds *)
let can_retain_speech ~turn_id_len ~item_encoded_len =
  turn_id_len <= max_pending_speech_turn_id_bytes
  && item_encoded_len <= max_pending_speech_item_bytes

(* audio meter: peak u16 -> segments of 5, noise floor 512,
   full scale 8192 (voice_strip meter shape) *)
let meter_segments peak =
  if peak <= audio_meter_noise_floor then 0
  else begin
    let span = audio_meter_full_scale - audio_meter_noise_floor in
    let v = min peak audio_meter_full_scale - audio_meter_noise_floor in
    1 + (v * (audio_meter_segments - 1) / span)
  end

(* transcript bound: MAX_TRANSCRIPT_BYTES per record,
   pending cells capped 32, replay 34, speech deliveries
   capped 16 -- oldest dropped first *)
let cap_list cap xs =
  let n = List.length xs in
  if n <= cap then xs
  else begin
    let rec drop k = function
      | [] -> []
      | _ :: rest when k > 0 -> drop (k - 1) rest
      | ys -> ys
    in
    drop (n - cap) xs
  end

let truncate_transcript text =
  if String.length text <= max_transcript_bytes then text
  else String.sub text 0 max_transcript_bytes

(* transport crate handle surface (codex-realtime-webrtc
   session.rs) as driven by the TUI, in call order *)
let transport_handle_api =
  [ "RealtimeWebrtcSession::is_supported";
    "RealtimeWebrtcSession::start(abort_registration, AudioDeviceSelection, VoiceCall)";
    "handle.set_microphone_muted(muted)";
    "handle.set_speaker_suppressed(suppressed)";
    "handle.apply_answer_sdp(sdp)";
    "handle.apply_answer_sdp_with_bootstrap(sdp, CallBootstrap)";
    "handle.take_error() -> Option<(ConnectionError, String)>";
    "handle.take_microphone_peak() -> u16";
    "handle.take_speaker_peak() -> u16";
    "handle.close()" ]

(* helper-process client surface (client.rs): devices are
   local even for remote app servers *)
let transport_client_api =
  [ "open_devices(AudioDeviceSelection)";
    "list_devices(AudioDeviceKind)";
    "set_audio_controls(AudioControls)";
    "inspect_audio() -> AudioState";
    "start_transport"; "apply_answer(SessionDescription)";
    "initialize_runtime"; "connect(package, build_commit)"; "close" ]

(* protocol.rs frame codec: length-prefixed JSON messages
   to the helper; SDP offer/answer as SessionDescription *)
let transport_protocol =
  [ "SessionDescription::into_sdp"; "encode_frame(Message)";
    "decode_frame(frame)"; "read_message(reader)" ]
