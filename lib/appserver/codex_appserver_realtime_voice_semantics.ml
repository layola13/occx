(* Completeness deepening round 14 (overall round 13, appserver
   line): behavioral 1:1 transcription of the realtime / voice
   Partial modules that earlier rounds only noted generically
   (backend/long-tail notes): app-server voice_backend,
   extensions/audio_transcripts, request_processors/
   realtime_history, app-server-protocol protocol/v2/realtime and
   protocol/v2/realtime_history (openai/codex 52baeae).  Voice
   Backend observer admission and endpoint trust rules, guardian
   audio-transcription eligibility and deadline handling, the
   persisted realtime-history read shape, and the full v2 realtime
   wire surface (items, start/append/stop/list-voices, timeline
   projection, notifications); live websocket/WebRTC/sideband,
   backend transcription and thread-store backends stay in
   COVERAGE.md.  Overlap registered only: ococ lib/json.ml shapes
   overlap in JSON framing and existing-call start validation
   overlaps codex_appserver_turn_message_processor_semantics.ml;
   no ococ code linked or copied. *)

let transcribed_modules =
  [
    ("app-server/src/voice_backend.rs", 143);
    ("app-server/src/extensions/audio_transcripts.rs", 100);
    ("app-server/src/request_processors/realtime_history.rs", 38);
    ("app-server-protocol/src/protocol/v2/realtime.rs", 612);
    ("app-server-protocol/src/protocol/v2/realtime_history.rs", 84);
  ]

(* ---------- shared helpers ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let strip_suffix suffix s =
  if ends_with suffix s then
    String.sub s 0 (String.length s - String.length suffix)
  else s

let rec trim_trailing_slashes s =
  if ends_with "/" s && String.length s > 0 then
    trim_trailing_slashes (String.sub s 0 (String.length s - 1))
  else s

let contains_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---------- protocol/v2/realtime.rs: item wire ---------- *)

(* ThreadRealtimeItem is camelCase; observedAtMs is defaulted and
   skipped when absent; the content enum is flattened into the item
   under its "type" tag with camelCase variant and field names. *)
let realtime_item_fields =
  [ "id"; "realtimeSessionId"; "observedAtMs" ]

let realtime_item_observed_at_serialized = function
  | None -> false
  | Some _ -> true

type realtime_item_content =
  | Realtime_session_started
  | Frame of string * string (* voice_transcript role, text *)
  | Transcript_segment of string * string (* role, text *)
  | Bem_item_promoted of string * string * string
    (* turn_id, item_id, presentation wire *)
  | Realtime_session_closed of string (* outcome wire *)
  | Turn_input_accepted of
      string * string * string * string list * string * string
    (* handoff, turn, mode, source events, input item, input *)
  | Session_input_saved of string * string list * string * string
(* reason, source events, input item, input *)

let realtime_item_content_tag = function
  | Realtime_session_started -> "realtimeSessionStarted"
  | Frame _ -> "frame"
  | Transcript_segment _ -> "transcriptSegment"
  | Bem_item_promoted _ -> "bemItemPromoted"
  | Realtime_session_closed _ -> "realtimeSessionClosed"
  | Turn_input_accepted _ -> "turnInputAccepted"
  | Session_input_saved _ -> "sessionInputSaved"

let realtime_item_content_fields = function
  | Realtime_session_started -> []
  | Frame _ -> [ "channels" ]
  | Transcript_segment _ -> [ "role"; "text" ]
  | Bem_item_promoted _ -> [ "turnId"; "itemId"; "presentation" ]
  | Realtime_session_closed _ -> [ "outcome" ]
  | Turn_input_accepted _ ->
      [
        "handoffId";
        "turnId";
        "mode";
        "sourceEventIds";
        "inputItemId";
        "input";
      ]
  | Session_input_saved _ ->
      [ "reason"; "sourceEventIds"; "inputItemId"; "input" ]

(* A frame holds at most one payload per channel sharing one id,
   observation time and seal; voice_transcript is currently the
   required (only) channel, and its fields keep snake_case (the
   channels/transcript structs carry no rename_all). *)
let realtime_frame_channel_fields = [ "voice_transcript" ]
let realtime_voice_transcript_fields = [ "role"; "text" ]

let realtime_transcript_role_wire = function
  | `User -> "user"
  | `Assistant -> "assistant"

let realtime_handoff_mode_wire = function
  | `Start -> "start"
  | `Steer -> "steer"

let realtime_session_input_reason_wire = function
  | `Chunk -> "chunk"
  | `Session_end -> "sessionEnd"

let realtime_session_outcome_wire = function
  | `Ended -> "ended"
  | `Failed -> "failed"

(* BEM presentation is type-tagged camelCase; only the inline
   visualization arm carries a payload (index). *)
let realtime_bem_presentation_wire = function
  | `Whole_item -> ("wholeItem", [])
  | `Inline_markdown -> ("inlineMarkdown", [])
  | `Inline_visualization index ->
      ("inlineVisualization", [ ("index", index) ])

(* from_persisted preserves the canonical sealed shape (frame stays
   frame; the closed arm drops every core field but outcome); the
   plain From conversion used by live/mixed timelines rewrites a
   frame to its transcriptSegment. *)
let realtime_item_from_persisted content = content

let realtime_item_live_projection = function
  | Frame (role, text) -> Transcript_segment (role, text)
  | other -> other

(* ---------- protocol/v2/realtime.rs: audio + start ---------- *)

(* Audio chunk fields are camelCase; the core frame conversion is
   the identity on every field in both directions. *)
let realtime_audio_chunk_fields =
  [
    "data";
    "sampleRate";
    "numChannels";
    "samplesPerChannel";
    "itemId";
  ]

type realtime_audio_chunk = {
  data : string;
  sample_rate : int;
  num_channels : int;
  samples_per_channel : int option;
  item_id : string option;
}

let realtime_audio_chunk_of_core chunk = chunk
let realtime_audio_chunk_to_core chunk = chunk

(* Start params: threadId and outputModality are the only required
   fields; backendReasoningStatus defaults false and is skipped
   when false; prompt is a double option (absent vs null vs value)
   skipped only when absent; every other knob is optional-nullable.
   initialItems is v3-only, at most 128 items and 8,192 estimated
   text tokens in total; codexResponseHandoffMode defaults to
   thinking and is ignored by v1/v2; includeStartupContext omitted
   or null includes startup context. *)
let realtime_start_required_fields = [ "threadId"; "outputModality" ]

let realtime_start_optional_nullable_fields =
  [
    "clientManagedHandoffs";
    "delegationAckFiller";
    "flushTranscriptTailOnSessionEnd";
    "codexResponsesAsItems";
    "codexResponseItemPrefix";
    "codexResponseHandoffMode";
    "codexResponseHandoffChannelPrefixes";
    "model";
    "includeStartupContext";
    "initialItems";
    "realtimeStartInstructions";
    "realtimeEndInstructions";
    "prompt";
    "realtimeSessionId";
    "voiceSessionId";
    "transport";
    "version";
  ]

let realtime_start_backend_reasoning_serialized value = value

let realtime_start_prompt_serialized = function
  | None -> false (* absent *)
  | Some _ -> true (* explicit null or a value *)

let realtime_initial_items_max = 128
let realtime_initial_items_max_estimated_tokens = 8192

let realtime_initial_items_admitted ~version ~count
    ~estimated_tokens =
  version = `V3 && count <= realtime_initial_items_max
  && estimated_tokens <= realtime_initial_items_max_estimated_tokens

let realtime_handoff_mode_default = "thinking"

let realtime_handoff_mode_applies = function
  | `V1 | `V2 -> false
  | `V3 -> true

let realtime_include_startup_context = function
  | None -> true
  | Some value -> value

(* Initial items carry a conversation text role (user/developer/
   assistant) plus text; append-text role defaults to user. *)
let conversation_text_role_wire = function
  | `User -> "user"
  | `Developer -> "developer"
  | `Assistant -> "assistant"

let realtime_append_text_role_default = `User

(* Transport is type-tagged camelCase: websocket, webrtc {sdp},
   existingCall {callId, useVoiceBackendObserver}; the observer
   flag defaults false, is skipped when false, and serializes as
   an optional. *)
type realtime_transport =
  | Transport_websocket
  | Transport_webrtc of string
  | Transport_existing_call of string * bool

let realtime_transport_tag = function
  | Transport_websocket -> "websocket"
  | Transport_webrtc _ -> "webrtc"
  | Transport_existing_call _ -> "existingCall"

let realtime_observer_flag_serialized value = value

(* Append/stop/list-voices shapes: every response is empty except
   list-voices, which returns the voices list; list-voices params
   are empty. *)
let realtime_append_audio_fields = [ "threadId"; "audio" ]
let realtime_append_text_fields = [ "threadId"; "text"; "role" ]
let realtime_append_speech_fields = [ "threadId"; "text" ]
let realtime_stop_fields = [ "threadId" ]
let realtime_list_voices_params_fields = []
let realtime_list_voices_response_fields = [ "voices" ]

let realtime_empty_response_methods =
  [
    "thread/realtime/start";
    "thread/realtime/appendAudio";
    "thread/realtime/appendText";
    "thread/realtime/appendSpeech";
    "thread/realtime/stop";
  ]

(* Notifications (all camelCase, threadId first): started carries
   the nullable realtimeSessionId and the negotiated version;
   itemAdded carries the raw backend item JSON; itemStarted /
   itemCompleted carry the timeline item; transcript delta/done
   carry a plain string role; closed carries a nullable reason. *)
let realtime_notification_fields =
  [
    ("thread/realtime/started", [ "threadId"; "realtimeSessionId"; "version" ]);
    ("thread/realtime/itemAdded", [ "threadId"; "item" ]);
    ("thread/realtime/itemStarted", [ "threadId"; "item" ]);
    ( "thread/realtime/itemTranscriptDelta",
      [ "threadId"; "itemId"; "delta" ] );
    ("thread/realtime/itemCompleted", [ "threadId"; "item" ]);
    ("thread/realtime/transcriptDelta", [ "threadId"; "role"; "delta" ]);
    ("thread/realtime/transcriptDone", [ "threadId"; "role"; "text" ]);
    ("thread/realtime/outputAudioDelta", [ "threadId"; "audio" ]);
    ("thread/realtime/sdp", [ "threadId"; "sdp" ]);
    ("thread/realtime/error", [ "threadId"; "message" ]);
    ("thread/realtime/closed", [ "threadId"; "reason" ]);
  ]

(* ---------- voice_backend.rs ---------- *)

let voice_backend_endpoint_env = "CODEX_VOICE_BACKEND_URL"

(* The one trusted hosted observer route (core
   is_voice_backend_url is an exact string match). *)
let trusted_voice_backend_url =
  "https://chatgpt.com/backend-api/codex-voice/live"

let is_voice_backend_url url = url = trusted_voice_backend_url

type connection_origin =
  | Origin_stdio
  | Origin_in_process
  | Origin_websocket
  | Origin_remote_control

let origin_is_local = function
  | Origin_stdio | Origin_in_process -> true
  | Origin_websocket | Origin_remote_control -> false

(* Minimal URL decomposition for the loopback gate: scheme, host,
   path, and the presence of username/password/query/fragment.
   Unparseable input (no scheme://host) is invalid. *)
type parsed_url = {
  scheme : string;
  host : string;
  path : string;
  username : string;
  has_password : bool;
  has_query : bool;
  has_fragment : bool;
}

let parse_url url =
  let find_sub_from needle start =
    let n = String.length needle and h = String.length url in
    let rec go i =
      if i + n > h then None
      else if String.sub url i n = needle then Some i
      else go (i + 1)
    in
    go start
  in
  match find_sub_from "://" 0 with
  | None -> None
  | Some sep ->
      let scheme = String.sub url 0 sep in
      let rest_start = sep + 3 in
      let rest =
        String.sub url rest_start (String.length url - rest_start)
      in
      if scheme = "" || rest = "" then None
      else
        let authority_end =
          let rec go i =
            if i >= String.length rest then String.length rest
            else if
              rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#'
            then i
            else go (i + 1)
          in
          go 0
        in
        let authority = String.sub rest 0 authority_end in
        let tail =
          String.sub rest authority_end
            (String.length rest - authority_end)
        in
        let username, has_password, hostport =
          match
            let rec last_at i =
              if i < 0 then None
              else if authority.[i] = '@' then Some i
              else last_at (i - 1)
            in
            last_at (String.length authority - 1)
          with
          | None -> ("", false, authority)
          | Some at ->
              let userinfo = String.sub authority 0 at in
              let hostport =
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
              in
              let user, has_pw =
                match String.index_opt userinfo ':' with
                | None -> (userinfo, false)
                | Some colon -> (String.sub userinfo 0 colon, true)
              in
              (user, has_pw, hostport)
        in
        let host =
          if starts_with "[" hostport then
            match String.index_opt hostport ']' with
            | Some close -> String.sub hostport 1 (close - 1)
            | None -> hostport
          else
            match String.index_opt hostport ':' with
            | None -> hostport
            | Some colon -> String.sub hostport 0 colon
        in
        if host = "" then None
        else
          let has_fragment = contains_sub "#" tail in
          let before_fragment =
            match String.index_opt tail '#' with
            | None -> tail
            | Some i -> String.sub tail 0 i
          in
          let has_query = contains_sub "?" before_fragment in
          let path =
            match String.index_opt before_fragment '?' with
            | None -> before_fragment
            | Some i -> String.sub before_fragment 0 i
          in
          Some
            {
              scheme;
              host;
              path = (if path = "" then "/" else path);
              username;
              has_password;
              has_query;
              has_fragment;
            }

let host_is_loopback host =
  host = "localhost" || host = "::1" || starts_with "127." host

let loopback_endpoint_error =
  "Voice Backend requires a trusted ChatGPT observer URL or a \
   loopback HTTP(S) endpoint"

(* loopback_endpoint: http/https only, loopback host only, no
   username/password/query/fragment; the returned URL is the
   normalized serialization (empty path becomes "/"). *)
let loopback_endpoint configured =
  match parse_url configured with
  | None -> Error "Invalid Voice Backend endpoint"
  | Some parsed ->
      if
        (parsed.scheme <> "http" && parsed.scheme <> "https")
        || not (host_is_loopback parsed.host)
        || parsed.username <> "" || parsed.has_password
        || parsed.has_query || parsed.has_fragment
      then Error loopback_endpoint_error
      else
        Ok
          (parsed,
           if ends_with "/" configured || contains_sub "/" (String.sub configured (String.length parsed.scheme + 3) (String.length configured - String.length parsed.scheme - 3))
           then configured
           else configured ^ "/")

(* validate_endpoint (preview / non-live calls): local connection
   first, then a configured endpoint, then either the exact
   trusted route or a loopback endpoint. *)
let validate_voice_endpoint ~origin ~configured =
  if not (origin_is_local origin) then
    Error "Voice Backend requires a local app-server connection"
  else
    match configured with
    | None -> Error "Voice Backend is not configured on this host"
    | Some url ->
        if is_voice_backend_url url then Ok url
        else
          (match loopback_endpoint url with
           | Ok (_, normalized) -> Ok normalized
           | Error e -> Error e)

(* live_voice_endpoints: root strips trailing slashes and one
   /backend-api suffix; the gateway is {root}/realtime/v1.  When
   the derived live URL is the trusted route, a configured
   override must match it exactly.  Otherwise (local development)
   both root and configured endpoint must be loopback, the gateway
   root path must be "/" and the sideband path must end /live. *)
let live_voice_endpoints ~chatgpt_base_url ~configured =
  let base = trim_trailing_slashes chatgpt_base_url in
  let root = strip_suffix "/backend-api" base in
  let expected = root ^ "/backend-api/codex-voice/live" in
  let gateway = root ^ "/realtime/v1" in
  if is_voice_backend_url expected then
    match configured with
    | Some url when url <> expected ->
        Error "Voice Backend requires a matching ChatGPT gateway"
    | _ -> Ok (gateway, expected)
  else
    match configured with
    | None -> Error "Voice Backend is not configured on this host"
    | Some endpoint -> (
        match (loopback_endpoint root, loopback_endpoint endpoint) with
        | Ok (gateway_url, _), Ok (sideband_url, normalized) ->
            if
              gateway_url.path <> "/"
              || not (ends_with "/live" sideband_url.path)
            then
              Error
                "Voice Backend requires a loopback gateway and \
                 /live observer"
            else Ok (gateway, normalized)
        | Error e, _ -> Error e
        | _, Error e -> Error e)

(* observer_url routing: a live_ call from stdio without an
   override, or from in-process with any override state, derives
   endpoints from the ChatGPT base; everything else (preview
   calls, stdio with an override, network origins) goes through
   validate_endpoint. *)
let voice_observer_url ~origin ~chatgpt_base_url ~call_id ~configured
    =
  let live_route =
    starts_with "live_" call_id
    &&
    match (origin, configured) with
    | Origin_stdio, None -> true
    | Origin_in_process, _ -> true
    | _ -> false
  in
  if live_route then
    match live_voice_endpoints ~chatgpt_base_url ~configured with
    | Ok (_, sideband) -> Ok sideband
    | Error e -> Error e
  else validate_voice_endpoint ~origin ~configured

(* observer_endpoint: only an existingCall transport with the
   observer flag opts in; anything else passes params through with
   no sideband.  The endpoint is resolved before the version
   check, so an endpoint error wins over an unsupported version;
   an omitted version defaults to v3 and is written back. *)
type observer_decision =
  | Observer_not_selected
  | Observer_attached of string (* sideband url, version forced v3 *)
  | Observer_rejected of string

let voice_observer_endpoint ~origin ~chatgpt_base_url ~transport
    ~version ~configured =
  match transport with
  | Some (Transport_existing_call (call_id, true)) -> (
      match
        voice_observer_url ~origin ~chatgpt_base_url ~call_id
          ~configured
      with
      | Error e -> Observer_rejected e
      | Ok sideband ->
          let version = Option.value version ~default:`V3 in
          if version <> `V3 then
            Observer_rejected "Voice Backend requires realtime v3"
          else Observer_attached sideband)
  | _ -> Observer_not_selected

(* cli_voice_gateway: the embedded CLI selects Live only when the
   derived endpoints resolve; any failure is None (no gateway),
   never an error. *)
let cli_voice_gateway ~chatgpt_base_url ~configured =
  match live_voice_endpoints ~chatgpt_base_url ~configured with
  | Ok (gateway, _) -> Some gateway
  | Error _ -> None

(* ---------- extensions/audio_transcripts.rs ---------- *)

(* The provider is installed at thread start only when the
   guardian audio-transcription feature is on (get_or_init: an
   existing provider is kept). *)
let audio_transcripts_install ~feature_enabled ~already_installed =
  feature_enabled && not already_installed

(* prepare() eligibility: guardian approval and transcription
   features plus a first-party auth path; per-app/link/tool
   overrides can still invoke guardian on a manual turn, so this
   gate only scopes fresh inline recordings at admission. *)
let audio_transcription_eligible ~guardian_approval
    ~guardian_audio_transcription ~first_party_auth_path =
  guardian_approval && guardian_audio_transcription
  && first_party_auth_path

let transcription_timeout_secs = 30

(* One 30s deadline covers authorization and all clips.  No
   ChatGPT credentials makes the backend ineligible (no
   transcriber at all); a client-construction error or a connect
   timeout yields a no-op transcriber (capture fails closed
   without retrying auth per clip). *)
type transcription_connect =
  | Connect_no_chatgpt_auth
  | Connect_client_ready
  | Connect_client_error
  | Connect_timed_out

type transcription_provider =
  | Provider_none
  | Provider_noop
  | Provider_live

let transcription_provider_of_connect = function
  | Connect_no_chatgpt_auth -> Provider_none
  | Connect_client_ready -> Provider_live
  | Connect_client_error | Connect_timed_out -> Provider_noop

(* Clip loop: recordings zip with transcript slots in order; the
   loop breaks before a clip once the deadline is reached and on
   a clip timeout; a backend error clears that slot and continues
   (errors are never logged: they can contain audio or speech).
   The client and credentials are scoped to one item and never
   retained for replay. *)
type clip_outcome =
  | Clip_transcribed of string
  | Clip_backend_error
  | Clip_timed_out

let transcribe_slots ~deadline clips =
  let rec go acc = function
    | [] -> List.rev acc
    | (started_at, outcome) :: rest ->
        if started_at >= deadline then
          List.rev acc
          @ List.map (fun _ -> None) ((started_at, outcome) :: rest)
        else
          (match outcome with
           | Clip_transcribed text -> go (Some text :: acc) rest
           | Clip_backend_error -> go (None :: acc) rest
           | Clip_timed_out ->
               List.rev acc
               @ List.map (fun _ -> None)
                   ((started_at, outcome) :: rest))
  in
  go [] clips

(* ---------- realtime_history (protocol + processor) ---------- *)

(* List params are camelCase and optional-nullable except
   threadId; fromObservedAtMs is inclusive, toObservedAtMs
   exclusive; order defaults to observedAt (canonical observation
   time, then committed position) over position; eventId is a
   required exact event (pending until projected; explicit
   filters can exclude a known event); snapshotEnd is the
   exclusive committed position delimiting an immutable snapshot;
   requiredThroughPosition stays pending until projected. *)
let realtime_list_params_fields =
  [
    "threadId";
    "sessionId";
    "fromObservedAtMs";
    "toObservedAtMs";
    "order";
    "afterPosition";
    "eventId";
    "cursor";
    "limit";
    "snapshotEnd";
    "requiredThroughPosition";
  ]

let realtime_order_wire = function
  | `Observed_at -> "observedAt"
  | `Position -> "position"

let realtime_order_default = `Observed_at
let realtime_list_default_limit = 100

let realtime_list_limit = function
  | None -> realtime_list_default_limit
  | Some limit -> limit

let realtime_entry_in_observed_range ~from_ms ~to_ms ~observed_at_ms
    =
  (match from_ms with None -> true | Some lo -> observed_at_ms >= lo)
  && match to_ms with None -> true | Some hi -> observed_at_ms < hi

(* Sort keys: observedAt order is (observed_at, position);
   position order is position alone, including events sealed
   after older snapshots. *)
let realtime_entry_sort_key ~order ~observed_at_ms ~position =
  match order with
  | `Observed_at -> (observed_at_ms, position)
  | `Position -> (position, position)

let realtime_coverage_wire = function
  | `Unsupported -> "unsupported"
  | `Pending -> "pending"
  | `Ready -> "ready"

let realtime_list_response_fields =
  [
    "data";
    "nextCursor";
    "snapshotEnd";
    "projectedThroughItemIndex";
    "coverage";
  ]

let realtime_entry_fields = [ "position"; "item" ]

(* The processor serves the page straight from the thread store
   without acquiring a runtime; only the thread id is validated
   locally, with the invalid-request wording below, and store
   failures map through the paginated-history error. *)
let realtime_list_invalid_thread_id detail =
  "invalid thread id: " ^ detail

let realtime_list_acquires_runtime = false
