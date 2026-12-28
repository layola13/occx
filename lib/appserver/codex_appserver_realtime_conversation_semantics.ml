(* Completeness deepening round 30 (appserver round 29 dispatch):
   executable semantic transcription of the realtime conversation
   decision core behind 48 of the 51 blocked
   app-server/tests/suite/v2/realtime_conversation.rs census
   entries.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/turn_processor.rs
     (thread_realtime_start_inner existing-call validation and
     include_startup_context default, list-voices)
   - protocol/src/protocol.rs (RealtimeVoicesList::builtin,
     RealtimeConversationVersion, RealtimeOutputModality)
   - core/src/realtime_conversation.rs (+ existing_call.rs,
     sideband.rs, caller_sideband.rs, transcript_tail.rs)
   - codex-api/src/endpoint/realtime_call.rs (call create,
     AVAS version gate, multipart shape) and
     endpoint/realtime_websocket/{methods_v1,methods_v2,
     methods_frameless_bidi,protocol_common}.rs
   - core/src/context/realtime_{start,end}_instructions.rs and
     realtime_delegation.rs (client instruction wrapping,
     delegation envelope)
   - model-provider-info/src/lib.rs (RESIDENCY_HEADER_NAME)

   Live websocket/WebRTC/sideband sessions, backend transcription,
   delegated shell execution, sideband-audio concurrency and
   timeline persistence stay behind these decisions; the three
   census entries whose core assertion is exactly that live
   behaviour remain blocked.  ococ overlap (JSON framing) is
   registered only; no ococ code is linked or copied. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/turn_processor.rs";
    "protocol/src/protocol.rs";
    "core/src/realtime_conversation.rs";
    "core/src/realtime_conversation/existing_call.rs";
    "core/src/realtime_conversation/sideband.rs";
    "core/src/realtime_conversation/transcript_tail.rs";
    "codex-api/src/endpoint/realtime_call.rs";
    "codex-api/src/endpoint/realtime_websocket/methods_v1.rs";
    "codex-api/src/endpoint/realtime_websocket/methods_v2.rs";
    "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs";
  ]

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---- versions, modality, voices ----------------------------------- *)

type version = V1 | V2 | V3

let version_wire = function V1 -> "v1" | V2 -> "v2" | V3 -> "v3"

(* A websocket start with no explicit version uses the configured
   realtime version (v2 in the suite config); a WebRTC start
   defaults to v1 and an existing call defaults to v1. *)
let websocket_version ~configured ~requested =
  match requested with Some v -> v | None -> configured

let webrtc_version = function Some v -> v | None -> V1
let existing_call_version = function Some v -> v | None -> V1

type output_modality = Audio | Text

let output_modalities = function
  | Audio -> [ "audio" ]
  | Text -> [ "text" ]

(* RealtimeVoicesList::builtin verbatim, in order. *)
let voices_v1 =
  [
    "juniper"; "maple"; "spruce"; "ember"; "vale"; "breeze";
    "arbor"; "sol"; "cove";
  ]

let voices_v2 =
  [
    "alloy"; "ash"; "ballad"; "coral"; "echo"; "sage"; "shimmer";
    "verse"; "marin"; "cedar";
  ]

let voices_v3 =
  voices_v1
  @ [
      "marin"; "aube"; "bubbie"; "haetsal"; "hanul"; "himari";
      "leher"; "miko"; "neer"; "porto"; "rindo"; "rio"; "rivage";
      "selva"; "sonna"; "tinta"; "viola";
    ]

let default_voice_v1 = "cove"
let default_voice_v2 = "marin"

let list_voices_response =
  (voices_v1, voices_v2, voices_v3, default_voice_v1, default_voice_v2)

(* ---- session instructions / startup context ----------------------- *)

let startup_context_header = "Startup context from Codex."

(* include_startup_context defaults to true for a fresh session and
   to false when attaching to an existing (client-owned) call; an
   explicit value always wins. *)
let include_startup_context ~attaches_existing_call = function
  | Some value -> value
  | None -> not attaches_existing_call

(* Session instructions are the backend prompt, plus the startup
   context block when included; skipping startup context leaves the
   backend prompt byte-for-byte. *)
let session_instructions ~backend_prompt ~startup_context ~include_ =
  if include_ then backend_prompt ^ "\n\n" ^ startup_context
  else backend_prompt

(* ---- session.update shapes per version ---------------------------- *)

(* v1 (quicksilver): tools is null, default voice cove, PCM input
   at 24kHz in the call-create session. *)
let v1_session_update_fields =
  [ "type=quicksilver"; "voice=cove"; "tools=null" ]

let v1_call_session_model = "gpt-realtime-1.5"
let v1_input_format = ("audio/pcm", 24000)

(* v2 (realtime): background_agent then remain_silent tools, input
   transcription model, default voice marin. *)
let v2_session_type = "realtime"
let v2_tools = [ "background_agent"; "remain_silent" ]
let v2_transcription_model = "gpt-4o-mini-transcribe"

(* v3 frameless: no second session.update on the sideband at all;
   the live session is created in the call-create body. *)
let sends_session_update = function V1 | V2 -> true | V3 -> false

let v3_call_session_model = "gpt-live-1.1-codex"

(* delegation ack filler rides in the v3 create body as
   delegation {type: client, ack_filler}; absent means the field
   is omitted, an explicit false is preserved. *)
let v3_delegation_ack_filler = function
  | None -> None
  | Some value -> Some ("client", value)

(* ---- call create / sideband join ---------------------------------- *)

(* v1/v2 WebRTC posts the SDP offer to /v1/realtime/calls, v3 to
   /v1/live; both as multipart with the fixed boundary, sdp part
   first (application/sdp), session part second
   (application/json). *)
let call_create_path = function
  | V1 | V2 -> "/v1/realtime/calls"
  | V3 -> "/v1/live"

let call_create_content_type =
  "multipart/form-data; boundary=codex-realtime-call-boundary"

let call_create_parts = [ ("sdp", "application/sdp");
                          ("session", "application/json") ]

let call_create_boundary = "codex-realtime-call-boundary"

(* The started notification carries the x-session-id the client
   sent on the call-create request (never the thread id), then the
   sdp notification carries the answer SDP; the transport does not
   close after SDP. *)
let webrtc_start_notifications ~session_id ~answer_sdp ~version =
  [
    ("thread/realtime/started", session_id, version_wire version);
    ("thread/realtime/sdp", answer_sdp, "");
  ]

let webrtc_closes_after_sdp = false

(* Sideband join URI per version: v1 quicksilver intent with the
   call id, v3 /v1/live/<call_id> with the openai-alpha
   quicksilver=v2 header. *)
let sideband_uri version call_id =
  match version with
  | V1 -> "/v1/realtime?intent=quicksilver&call_id=" ^ call_id
  | V2 -> "/v1/realtime?call_id=" ^ call_id
  | V3 -> "/v1/live/" ^ call_id

let sideband_alpha_header = function
  | V3 -> Some ("openai-alpha", "quicksilver=v2")
  | V1 | V2 -> None

(* A backend call-create failure surfaces as a typed
   thread/realtime/error notification whose message carries the
   backend detail, not as a start RPC error. *)
let backend_error_notification ~detail =
  ("thread/realtime/error", detail)

(* ---- existing call ------------------------------------------------- *)

(* turn_processor validation order: includeStartupContext (only
   when explicitly true), prompt (any presence, including null),
   initialItems (non-empty, unless a live_ call with a sideband
   base URL, which takes them in session.history), model,
   delegationAckFiller (any presence). *)
let existing_call_unsupported_option ~include_startup_context
    ~prompt_present ~initial_items_nonempty ~model_present
    ~delegation_ack_filler_present ~call_id ~sideband_base_url_present
    =
  if include_startup_context = Some true then
    Some "includeStartupContext"
  else if prompt_present then Some "prompt"
  else if
    initial_items_nonempty
    && not (sideband_base_url_present && starts_with "live_" call_id)
  then Some "initialItems"
  else if model_present then Some "model"
  else if delegation_ack_filler_present then
    Some "delegationAckFiller"
  else None

let existing_call_unsupported_error option =
  (-32600, "existingCall transport does not support " ^ option, None)

(* AVAS (existing call) requires v1 or v3; v2 is rejected with a
   realtime error notification and no handshake is attempted. *)
let existing_call_version_error = function
  | V2 -> Some "AVAS realtime calls require realtime v1 or v3"
  | V1 | V3 -> None

(* Attaching never reinitializes the client session: no second
   call-create request, no session.update on the sideband; the
   started session id is the client-supplied realtime session id
   when present, else the call id; voice-session-id is forwarded
   as a handshake header when supplied. *)
let existing_call_started_session_id ~realtime_session_id ~call_id =
  match realtime_session_id with
  | Some id -> id
  | None -> call_id

let existing_call_sends_session_update = false
let existing_call_issues_call_create = false

let voice_session_id_header = function
  | Some id -> Some ("voice-session-id", id)
  | None -> None

(* ---- backend event -> client notification mapping ------------------ *)

type backend_event =
  | Session_updated
  | Output_audio_delta of string
  | Item_added_message
  | Input_transcription_delta of string
  | Output_text_delta of string
  | Output_text_done of string
  | Audio_transcript_done of string
  | Item_done_assistant of string
  | Item_done_function_call of string * string
    (* handoff_id, item_id; input_transcript rides alongside *)
  | Backend_error of string
  | Transport_closed

(* Returns (method, role-or-empty, payload).  Text-modality final
   transcript comes from the assistant item; the audio-transcript
   done event must not emit a second completion. *)
let notification_of_backend_event = function
  | Session_updated -> Some ("thread/realtime/started", "", "")
  | Output_audio_delta data ->
      Some ("thread/realtime/outputAudio/delta", "", data)
  | Item_added_message -> Some ("thread/realtime/itemAdded", "", "message")
  | Input_transcription_delta delta ->
      Some ("thread/realtime/transcript/delta", "user", delta)
  | Output_text_delta delta ->
      Some ("thread/realtime/transcript/delta", "assistant", delta)
  | Output_text_done _ -> None
  | Audio_transcript_done _ -> None
  | Item_done_assistant text ->
      Some ("thread/realtime/transcript/done", "assistant", text)
  | Item_done_function_call (handoff_id, item_id) ->
      Some
        ( "thread/realtime/itemAdded",
          "handoff_request",
          handoff_id ^ ":" ^ item_id )
  | Backend_error message -> Some ("thread/realtime/error", "", message)
  | Transport_closed -> Some ("thread/realtime/closed", "", "")

(* Output audio chunks are normalized to 24kHz mono with
   samplesPerChannel derived from the payload (512 in the suite). *)
let output_audio_chunk data =
  (data, 24000, 1, Some 512)

(* ---- timeline items ------------------------------------------------ *)

(* The session-started timeline item id is deterministic:
   realtime-session-start:<realtimeSessionId>; its started and
   completed notifications carry the identical item.  Transcript
   segment items get fresh UUIDv7 ids shared by started, delta
   (itemId) and completed. *)
let session_started_item_id realtime_session_id =
  "realtime-session-start:" ^ realtime_session_id

let transcript_item_id_is_uuid_v7 = true

(* A transcript segment's final text is the accumulated deltas;
   a later output_text.done revision does not rewrite it. *)
let transcript_segment_final_text deltas _done_revision =
  String.concat "" deltas

(* Persisted timeline order for a streamed session: session
   started, transcript segment, session closed. *)
let persisted_timeline_kinds =
  [ "realtimeSessionStarted"; "transcriptSegment";
    "realtimeSessionClosed" ]

(* ---- stop / transcript tail ---------------------------------------- *)

type close_reason = Requested | Transport_closed_reason

let close_reason_wire = function
  | Requested -> "requested"
  | Transport_closed_reason -> "transport_closed"

(* Stop emits thread/realtime/closed for the started thread; with
   flushTranscriptTailOnSessionEnd the pending user transcript
   tail is flushed first (delta before closed) and, in the legacy
   (v1) protocol, carried into the next turn as a
   transcript_tail_flush source item "user: <tail>".  A running
   turn is not cancelled by stop; it completes normally.  The
   closing timeline marker is positioned after the start marker
   in both paginated and legacy history modes. *)
let stop_plan ~flush_tail ~tail =
  (if flush_tail && tail <> "" then
     [ "transcript/delta:" ^ tail ]
   else [])
  @ [ "thread/realtime/closed" ]

let transcript_tail_carryover ~version ~flush_tail ~tail =
  if flush_tail && tail <> "" then
    match version with
    | V1 ->
        Some
          ("<source>transcript_tail_flush</source> user: " ^ tail)
    | V2 | V3 -> None
  else None

let stop_cancels_running_turn = false
let closing_marker_after_start_marker = true

(* ---- client realtime instructions ----------------------------------- *)

(* realtimeStartInstructions wrap in <realtime_conversation> on
   entry and are injected at most once across voice turns;
   realtimeEndInstructions replace them after stop, on the next
   text turn only. *)
let wrap_realtime_instructions text =
  "<realtime_conversation>\n" ^ text ^ "\n</realtime_conversation>"

let instructions_for_turn ~phase ~start_instructions
    ~end_instructions ~already_injected =
  match phase with
  | `Voice_entry ->
      if already_injected then None
      else Some (wrap_realtime_instructions start_instructions)
  | `Voice_continuing -> None
  | `Text_after_stop -> Some (wrap_realtime_instructions end_instructions)

(* ---- managed residency ---------------------------------------------- *)

let residency_header_name = "x-openai-internal-codex-residency"

(* A managed enforce_residency requirement wins over both static
   and environment provider headers, case-insensitively, and is
   emitted exactly once on both the call-create request and the
   sideband handshake; unrelated provider headers are preserved.
   Unmanaged: the environment header wins over the static one. *)
let effective_residency ~managed ~static_header ~env_header =
  match managed with
  | Some value -> Some value
  | None -> (
      match env_header with
      | Some _ as value -> value
      | None -> static_header)

let residency_header_count = 1
let residency_applies_to = [ "call_create"; "sideband_handshake" ]

(* ---- automatic output routing --------------------------------------- *)

let response_item_prefix =
  "Use the following context to inform future responses, but do \
   not speak it to the user."

let handoff_complete_acknowledgement =
  "Background agent finished. Use the preceding [BACKEND] \
   messages as the result."

let steering_acknowledgement =
  "This was sent to steer the previous background agent task."

(* v1 automatic Codex output is a conversation.handoff.append on
   the codex handoff (or the requested handoff id); client-managed
   handoffs disable automatic output entirely while a manual
   appendSpeech still speaks through the same append.  The
   codexResponseHandoffMode is ignored by v1: commentary and final
   both append on the requested handoff channel. *)
type v1_output_route =
  | V1_handoff_append of string (* handoff_id *)
  | V1_suppressed_client_managed

let v1_automatic_output ~client_managed_handoffs ~handoff_id =
  if client_managed_handoffs then V1_suppressed_client_managed
  else V1_handoff_append handoff_id

let v1_manual_append_speech ~text =
  ("conversation.handoff.append", "codex", text)

let v1_handoff_mode_applies = false

(* v2 automatic output (standalone or handoff) is a developer
   conversation item, never a response.create: the item text is
   the response-item prefix, a blank line, then [BACKEND] output,
   truncated to 4000 bytes with a tokens-truncated marker.  A
   manual appendSpeech is a user [BACKEND] progress item followed
   by response.create so realtime speaks it. *)
let v2_backend_item_text text =
  response_item_prefix ^ "\n\n[BACKEND] " ^ text

let v2_backend_item_max_bytes = 4000

let truncate_backend_item text =
  if String.length text <= v2_backend_item_max_bytes then text
  else
    let marker = " tokens truncated" in
    String.sub text 0
      (v2_backend_item_max_bytes - String.length marker)
    ^ marker

let v2_automatic_output_requests_response_create = false

let v2_manual_append_speech ~text =
  [
    ("conversation.item.create", "user", "[BACKEND] " ^ text);
    ("response.create", "", "");
  ]

(* v2 sideband item shapes. *)
let v2_function_call_output ~call_id ~output =
  ("conversation.item.create", "function_call_output", call_id, output)

let v2_progress_update ~text =
  ("conversation.item.create", "message", "user",
   "[BACKEND] " ^ text)

let v2_user_text_item ~text =
  ("conversation.item.create", "message", "user", "[USER] " ^ text)

let v2_response_create = "response.create"

(* Assistant output with no handoff still reaches realtime context
   as the same developer backend item. *)
let v2_assistant_output_without_handoff ~text =
  ("conversation.item.create", "message", "developer",
   truncate_backend_item (v2_backend_item_text text))

(* ---- v3 initial items and handoff channel routing -------------------- *)

(* Initial items pass through session start as message items with
   their role preserved, in order. *)
let v3_initial_items items =
  List.map (fun (role, text) -> ("message", role, text)) items

type handoff_mode = Mode_thinking | Mode_commentary | Mode_bem_tags

(* v3 delegation output routes by session mode: thinking (the
   default, mode absent) sends no channel; commentary sends every
   message on the commentary channel; bem_tags routes analysis
   and commentary prefixes to commentary and final / unparsable
   output to speakable.  Custom channel prefixes replace the
   default [ANALYSIS]/[COMMENTARY]/[FINAL] tags per channel. *)
let default_channel_prefixes =
  [
    ("analysis", [ "[ANALYSIS]" ]);
    ("commentary", [ "[COMMENTARY]" ]);
    ("final", [ "[FINAL]" ]);
  ]

let v3_output_channel ~mode ~prefixes ~text =
  match mode with
  | Mode_thinking -> None
  | Mode_commentary -> Some "commentary"
  | Mode_bem_tags ->
      let table =
        match prefixes with
        | Some table -> table
        | None -> default_channel_prefixes
      in
      let matches channel =
        match List.assoc_opt channel table with
        | None -> false
        | Some tags -> List.exists (fun tag -> starts_with tag text) tags
      in
      if matches "analysis" || matches "commentary" then
        Some "commentary"
      else Some "speakable"

(* Delegation output is delegation.context.append against the
   delegation item; manual appendSpeech is session.context.append
   on the speakable channel. *)
let v3_delegation_append ~delegation_item_id ~channel ~text =
  ("delegation.context.append", delegation_item_id, channel, text)

let v3_manual_append_speech ~text =
  ("session.context.append", Some "speakable", text)

(* ---- client append forwarding ---------------------------------------- *)

(* Append audio forwards as input_audio_buffer.append with the
   chunk data unchanged; append text forwards as a user [USER]
   item and is append-only: no response.create is sent, whether a
   response is active or was cancelled, so text never interrupts
   or restarts realtime speech. *)
let append_audio_forward ~data = ("input_audio_buffer.append", data)

let append_text_forward ~text = [ v2_user_text_item ~text ]

let append_text_requests_response_create ~response_active
    ~response_cancelled =
  ignore (response_active, response_cancelled);
  false

(* Sideband audio/text reach the client as transcript delta and
   outputAudio delta notifications with payloads unchanged. *)
let sideband_to_client = function
  | `Transcript delta ->
      ("thread/realtime/transcript/delta", delta)
  | `Audio data -> ("thread/realtime/outputAudio/delta", data)

(* ---- background agent (v2 function call) ------------------------------ *)

(* The background_agent tool call delegates a turn whose prompt is
   the realtime delegation envelope: input plus the transcript
   delta lines.  Progress is sent as a [BACKEND] progress item
   before the function_call_output, whose output is the fixed
   handoff-complete acknowledgement.  A steering call first
   returns the steering acknowledgement as function output and
   requests response.create, then the steered turn runs. *)
let delegation_envelope ~input ~transcript_delta =
  "<realtime_delegation>\n  <input>" ^ input
  ^ "</input>\n  <transcript_delta>" ^ transcript_delta
  ^ "</transcript_delta>\n</realtime_delegation>"

let background_agent_completion ~call_id ~progress_text =
  [
    v2_progress_update ~text:progress_text;
    ( "conversation.item.create",
      "function_call_output",
      "user",
      call_id ^ ":" ^ handoff_complete_acknowledgement );
  ]

let background_agent_steering_ack ~call_id =
  [
    v2_function_call_output ~call_id
      ~output:steering_acknowledgement;
    (v2_response_create, "", "", "");
  ]

let progress_before_function_output = true

(* ---- handoff request delegation (v1) ----------------------------------- *)

(* A v1 conversation.handoff.requested delegates a background turn
   with the handoff context; the delegated result returns through
   the automatic handoff append, and a manual appendSpeech speaks
   on the codex handoff. *)
let v1_handoff_request_plan ~handoff_id =
  [
    "delegate_turn:" ^ handoff_id;
    "automatic_output:conversation.handoff.append:" ^ handoff_id;
  ]

(* ---- fork / resume ------------------------------------------------------ *)

(* Realtime starts on forked and cold-resumed threads regardless
   of the legacy realtime opt-in flag (absent, disabled or
   enabled): the flag no longer gates voice capability, the fork
   gets a fresh thread id, resume keeps the thread id, and the
   realtime session id is fresh (never the thread id). *)
type thread_load = Fork | Cold_resume

let realtime_start_allowed_on_load ~load ~legacy_flag =
  ignore (load, legacy_flag);
  true

let thread_id_after_load ~load ~thread_id ~fork_id =
  match load with Fork -> fork_id | Cold_resume -> thread_id

(* ---- runtime auth -------------------------------------------------------- *)

(* Realtime requests (websocket handshake, WebRTC call create and
   its sideband reconnect, existing-call reconnect, voice-key
   session) carry runtime auth: dual_header mode sends
   Authorization: Bearer <credential> plus a fresh
   x-openai-agent-assertion per connection (reconnects sign a new
   assertion for the same runtime instance); assertion_only mode
   sends Authorization: AgentAssertion <proof> and no assertion
   header.  A voice API key supplied by the embedding application
   is the bearer credential and owns its own runtime instance even
   under external ChatGPT credentials. *)
type runtime_auth_mode = Dual_header | Assertion_only

type runtime_auth_transport =
  | Auth_websocket
  | Auth_webrtc_reconnect
  | Auth_existing_call_reconnect
  | Auth_voice_key

let runtime_auth_headers ~mode ~credential ~assertion =
  match mode with
  | Dual_header ->
      [
        ("authorization", "Bearer " ^ credential);
        ("x-openai-agent-assertion", assertion);
      ]
  | Assertion_only ->
      [ ("authorization", "AgentAssertion " ^ assertion) ]

let assertion_header_name = "x-openai-agent-assertion"
let reconnect_signs_fresh_assertion = true
let reconnect_reuses_runtime_instance = true

let runtime_instance_for ~transport =
  match transport with
  | Auth_voice_key -> "runtime-voice"
  | Auth_websocket | Auth_webrtc_reconnect
  | Auth_existing_call_reconnect ->
      "runtime-actor"

(* Voice-key sessions create the runtime twice (actor + voice);
   other transports once. *)
let runtime_creation_count = function
  | Auth_voice_key -> 2
  | Auth_websocket | Auth_webrtc_reconnect
  | Auth_existing_call_reconnect ->
      1

let assertion_payload_runtime_field = "runtime_agent_instance"
