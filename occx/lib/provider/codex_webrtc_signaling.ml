(* WebRTC/realtime signaling semantics: the bounded helper
   control protocol that carries SDP offer/answer between the
   host and the voice helper process, plus the client/session
   state machines above it.
   Upstream: realtime-webrtc/src/{protocol,client,session,
   message_reader,helper_exit,voice_call}.rs. The SDP itself is
   created/consumed by Codex_realtime's call creation; ICE/DTLS/
   SRTP media stays inside the helper (consumer-side), exactly
   as upstream -- audio never crosses this pipe, and SDP (which
   contains ICE credentials) is bounded and redacted.
   Reuse: Codex_json for frame payloads. No ococ WebRTC helper
   protocol exists, so the semantics are transcribed new. *)

module J = Codex_json

let max_frame_bytes = 128 * 1024
let max_sdp_bytes = 64 * 1024
let max_chunk_bytes = 8192

(* ---------- protocol.rs ---------- *)

type audio_controls = {
  microphone_muted : bool;
  speaker_suppressed : bool;
}

type audio_state = { microphone_peak : int; speaker_peak : int }

type audio_device_kind = Input_device | Output_device

let audio_device_kind_to_string = function
  | Input_device -> "input"
  | Output_device -> "output"

type audio_device_selection = {
  microphone : string option;
  speaker : string option;
  channel : int list option;
}

type audio_device = {
  device_name : string;
  channels : int;
  is_default : bool;
}

(* SessionDescription: bounded at construction, redacted in
   diagnostics. *)
type session_description = string

let session_description_of_string value =
  if value = "" || String.length value > max_sdp_bytes then
    Error "invalid voice session description length"
  else Ok value

let session_description_debug _ = "SessionDescription([REDACTED])"

type call_bootstrap = { thread_id : string; model : string }

(* CallBootstrap::event: binds the ordered data channel to the
   same application as the fresh SDP offer. *)
let call_bootstrap_event bootstrap =
  J.to_string
    (J.obj
       [
         ("type", J.str "application.event");
         ( "event",
           J.obj
             [
               ("type", J.str "application.call.bootstrap");
               ( "app",
                 J.obj
                   [
                     ("product", J.str "codex");
                     ("model", J.str bootstrap.model);
                   ] );
               ( "app_prewarm",
                 J.obj [ ("thread_id", J.str bootstrap.thread_id) ] );
             ] );
       ])

(* RUNTIME_ENVIRONMENT: fixed child settings prevent native
   initialization from scanning system plugins or caches.
   (Linux values; Windows GST_REGISTRY is "NUL".) *)
let runtime_environment =
  [
    ("GST_PLUGIN_PATH", "");
    ("GST_PLUGIN_PATH_1_0", "");
    ("GST_PLUGIN_SYSTEM_PATH", "");
    ("GST_PLUGIN_SYSTEM_PATH_1_0", "");
    ("GST_REGISTRY", "/dev/null");
    ("GST_REGISTRY_UPDATE", "no");
    ("GST_REGISTRY_FORK", "no");
  ]

type message =
  | Hello of { protocol : int; build_commit : string }
  | Ready
  | Initialize_runtime
  | Runtime_ready
  | Claim_voice of { lock_path : string }
  | Voice_claimed
  | Start_transport
  | Offer of session_description
  | Apply_answer of {
      sdp : session_description;
      bootstrap : call_bootstrap option;
    }
  | Transport_ready
  | Transport_timed_out
  | List_devices of audio_device_kind
  | Device_list of audio_device list
  | Open_devices of audio_device_selection
  | Devices_opened
  | Set_audio_controls of audio_controls
  | Audio_controls_applied
  | Inspect_audio
  | Audio_state_msg of audio_state
  | Close
  | Closed

let controls_to_json c =
  J.obj
    [
      ("microphoneMuted", J.bool c.microphone_muted);
      ("speakerSuppressed", J.bool c.speaker_suppressed);
    ]

let selection_to_json s =
  let opt_str = function Some v -> J.str v | None -> J.null in
  J.obj
    [
      ("microphone", opt_str s.microphone);
      ("speaker", opt_str s.speaker);
      ( "channel",
        match s.channel with
        | Some channels -> J.arr (List.map J.int channels)
        | None -> J.null );
    ]

(* serde tag="type", rename_all/rename_all_fields camelCase,
   deny_unknown_fields. *)
let message_to_json = function
  | Hello { protocol; build_commit } ->
      J.obj
        [
          ("type", J.str "hello");
          ("protocol", J.int protocol);
          ("buildCommit", J.str build_commit);
        ]
  | Ready -> J.obj [ ("type", J.str "ready") ]
  | Initialize_runtime -> J.obj [ ("type", J.str "initializeRuntime") ]
  | Runtime_ready -> J.obj [ ("type", J.str "runtimeReady") ]
  | Claim_voice { lock_path } ->
      J.obj [ ("type", J.str "claimVoice"); ("lockPath", J.str lock_path) ]
  | Voice_claimed -> J.obj [ ("type", J.str "voiceClaimed") ]
  | Start_transport -> J.obj [ ("type", J.str "startTransport") ]
  | Offer sdp -> J.obj [ ("type", J.str "offer"); ("sdp", J.str sdp) ]
  | Apply_answer { sdp; bootstrap } ->
      J.obj
        ([
           ("type", J.str "applyAnswer");
           ("sdp", J.str sdp);
         ]
        @ (match bootstrap with
           | Some b ->
               [
                 ( "bootstrap",
                   J.obj
                     [
                       ("thread_id", J.str b.thread_id);
                       ("model", J.str b.model);
                     ] );
               ]
           | None -> []))
  | Transport_ready -> J.obj [ ("type", J.str "transportReady") ]
  | Transport_timed_out -> J.obj [ ("type", J.str "transportTimedOut") ]
  | List_devices kind ->
      J.obj
        [
          ("type", J.str "listDevices");
          ("kind", J.str (audio_device_kind_to_string kind));
        ]
  | Device_list devices ->
      J.obj
        [
          ("type", J.str "deviceList");
          ( "devices",
            J.arr
              (List.map
                 (fun d ->
                   J.obj
                     [
                       ("name", J.str d.device_name);
                       ("channels", J.int d.channels);
                       ("isDefault", J.bool d.is_default);
                     ])
                 devices) );
        ]
  | Open_devices selection ->
      J.obj
        [
          ("type", J.str "openDevices");
          ("selection", selection_to_json selection);
        ]
  | Devices_opened -> J.obj [ ("type", J.str "devicesOpened") ]
  | Set_audio_controls controls ->
      J.obj
        [
          ("type", J.str "setAudioControls");
          ("controls", controls_to_json controls);
        ]
  | Audio_controls_applied ->
      J.obj [ ("type", J.str "audioControlsApplied") ]
  | Inspect_audio -> J.obj [ ("type", J.str "inspectAudio") ]
  | Audio_state_msg state ->
      J.obj
        [
          ("type", J.str "audioState");
          ( "state",
            J.obj
              [
                ("microphonePeak", J.int state.microphone_peak);
                ("speakerPeak", J.int state.speaker_peak);
              ] );
        ]
  | Close -> J.obj [ ("type", J.str "close") ]
  | Closed -> J.obj [ ("type", J.str "closed") ]

let message_of_json json =
  let str_field name = J.get_string name json in
  let int_field name = J.get_int name json in
  let bool_field name = J.get_bool name json in
  (* deny_unknown_fields: exact field set per variant *)
  let fields =
    match json with J.Obj pairs -> List.map fst pairs | _ -> []
  in
  let exact expected =
    List.sort String.compare fields = List.sort String.compare expected
  in
  (* nested deny_unknown_fields + serde numeric ranges:
     u16 peaks/channels, NonZeroU16 channels, u32 protocol *)
  let exact_of value expected =
    match value with
    | J.Obj pairs ->
        List.sort String.compare (List.map fst pairs)
        = List.sort String.compare expected
    | _ -> false
  in
  let u16 value = value >= 0 && value <= 65535 in
  let u32 value = value >= 0 && value <= 4294967295 in
  match str_field "type" with
  | Some "hello" when exact [ "type"; "protocol"; "buildCommit" ] -> (
      match (int_field "protocol", str_field "buildCommit") with
      | Some protocol, Some build_commit when u32 protocol ->
          Some (Hello { protocol; build_commit })
      | _ -> None)
  | Some "ready" when exact [ "type" ] -> Some Ready
  | Some "initializeRuntime" when exact [ "type" ] -> Some Initialize_runtime
  | Some "runtimeReady" when exact [ "type" ] -> Some Runtime_ready
  | Some "claimVoice" when exact [ "type"; "lockPath" ] ->
      Option.map
        (fun lock_path -> Claim_voice { lock_path })
        (str_field "lockPath")
  | Some "voiceClaimed" when exact [ "type" ] -> Some Voice_claimed
  | Some "startTransport" when exact [ "type" ] -> Some Start_transport
  | Some "offer" when exact [ "type"; "sdp" ] -> (
      match str_field "sdp" with
      | Some sdp -> (
          match session_description_of_string sdp with
          | Ok sdp -> Some (Offer sdp)
          | Error _ -> None)
      | None -> None)
  | Some "applyAnswer"
    when exact [ "type"; "sdp" ] || exact [ "type"; "sdp"; "bootstrap" ] -> (
      match str_field "sdp" with
      | Some sdp -> (
          match session_description_of_string sdp with
          | Error _ -> None
          | Ok sdp ->
              let bootstrap =
                match J.get "bootstrap" json with
                | None -> Some None
                | Some b when exact_of b [ "thread_id"; "model" ] -> (
                    match
                      (J.get_string "thread_id" b, J.get_string "model" b)
                    with
                    | Some thread_id, Some model ->
                        Some (Some { thread_id; model })
                    | _ -> None)
                | Some _ -> None
              in
              Option.map
                (fun bootstrap -> Apply_answer { sdp; bootstrap })
                bootstrap)
      | None -> None)
  | Some "transportReady" when exact [ "type" ] -> Some Transport_ready
  | Some "transportTimedOut" when exact [ "type" ] -> Some Transport_timed_out
  | Some "listDevices" when exact [ "type"; "kind" ] -> (
      match str_field "kind" with
      | Some "input" -> Some (List_devices Input_device)
      | Some "output" -> Some (List_devices Output_device)
      | _ -> None)
  | Some "deviceList" when exact [ "type"; "devices" ] -> (
      match J.get_list "devices" json with
      | Some devices ->
          let parsed =
            List.map
              (fun d ->
                match
                  ( J.get_string "name" d,
                    J.get_int "channels" d,
                    J.get_bool "isDefault" d )
                with
                | Some device_name, Some channels, Some is_default
                  when exact_of d [ "name"; "channels"; "isDefault" ]
                       && u16 channels ->
                    Some { device_name; channels; is_default }
                | _ -> None)
              devices
          in
          if List.for_all Option.is_some parsed then
            Some (Device_list (List.filter_map Fun.id parsed))
          else None
      | None -> None)
  | Some "openDevices" when exact [ "type"; "selection" ] -> (
      match J.get "selection" json with
      | Some sel
        when exact_of sel [ "microphone"; "speaker"; "channel" ] ->
          let opt_str name =
            match J.get name sel with
            | Some (J.Str s) -> Some (Some s)
            | Some J.Null -> Some None
            | _ -> None
          in
          (match
             (opt_str "microphone", opt_str "speaker", J.get "channel" sel)
           with
           | Some microphone, Some speaker, channel ->
               let channel =
                 match channel with
                 | Some (J.Arr xs) ->
                     let ints =
                       List.map
                         (function
                           | J.Num raw -> int_of_string_opt raw | _ -> None)
                         xs
                     in
                     if
                       List.for_all
                         (function
                           | Some n -> n >= 1 && u16 n | None -> false)
                         ints
                     then Some (Some (List.filter_map Fun.id ints))
                     else None
                 | Some J.Null -> Some None
                 | _ -> None
               in
               Option.map
                 (fun channel ->
                   Open_devices { microphone; speaker; channel })
                 channel
           | _ -> None)
      | _ -> None)
  | Some "devicesOpened" when exact [ "type" ] -> Some Devices_opened
  | Some "setAudioControls" when exact [ "type"; "controls" ] -> (
      match J.get "controls" json with
      | Some c
        when exact_of c [ "microphoneMuted"; "speakerSuppressed" ] -> (
          match
            ( J.get_bool "microphoneMuted" c,
              J.get_bool "speakerSuppressed" c )
          with
          | Some microphone_muted, Some speaker_suppressed ->
              Some
                (Set_audio_controls { microphone_muted; speaker_suppressed })
          | _ -> None)
      | _ -> None)
  | Some "audioControlsApplied" when exact [ "type" ] ->
      Some Audio_controls_applied
  | Some "inspectAudio" when exact [ "type" ] -> Some Inspect_audio
  | Some "audioState" when exact [ "type"; "state" ] -> (
      match J.get "state" json with
      | Some s
        when exact_of s [ "microphonePeak"; "speakerPeak" ] -> (
          match
            (J.get_int "microphonePeak" s, J.get_int "speakerPeak" s)
          with
          | Some microphone_peak, Some speaker_peak
            when u16 microphone_peak && u16 speaker_peak ->
              Some (Audio_state_msg { microphone_peak; speaker_peak })
          | _ -> None)
      | _ -> None)
  | Some "close" when exact [ "type" ] -> Some Close
  | Some "closed" when exact [ "type" ] -> Some Closed
  | _ ->
      ignore (bool_field, int_field);
      None

(* encode_frame: u32 BE length + JSON payload, bounded. *)
let encode_frame message =
  let payload = J.to_string (message_to_json message) in
  if String.length payload > max_frame_bytes then
    Error "voice frame exceeds limit"
  else
    let len = String.length payload in
    let header =
      String.init 4 (fun i -> Char.chr ((len lsr (8 * (3 - i))) land 0xff))
    in
    Ok (header ^ payload)

(* decode_frame: Ok None = incomplete header/payload;
   Error = invalid length or invalid frame. *)
let decode_frame frame =
  if String.length frame < 4 then Ok None
  else
    let length =
      (Char.code frame.[0] lsl 24)
      lor (Char.code frame.[1] lsl 16)
      lor (Char.code frame.[2] lsl 8)
      lor Char.code frame.[3]
    in
    if length > max_frame_bytes || String.length frame > length + 4 then
      Error "invalid voice frame length"
    else if String.length frame < length + 4 then Ok None
    else
      let payload = String.sub frame 4 length in
      match J.of_string payload with
      | Ok json -> (
          match message_of_json json with
          | Some message -> Ok (Some message)
          | None -> Error "invalid voice frame")
      | Error _ -> Error "invalid voice frame"

(* message_reader.rs: bounded reassembly independent of pipe
   chunks; at most one 8KiB chunk + one partial frame retained. *)
type message_reader = {
  mutable pending : string;
  mutable frame : string;
}

let message_reader_create () = { pending = ""; frame = "" }

let message_reader_feed reader chunk =
  if chunk = "" || String.length chunk > max_chunk_bytes then
    Error "invalid voice helper output chunk"
  else begin
    reader.pending <- reader.pending ^ chunk;
    let rec drain acc =
      let target =
        if String.length reader.frame >= 4 then
          match decode_frame reader.frame with
          | Error err -> Error err
          | Ok _ ->
              let length =
                (Char.code reader.frame.[0] lsl 24)
                lor (Char.code reader.frame.[1] lsl 16)
                lor (Char.code reader.frame.[2] lsl 8)
                lor Char.code reader.frame.[3]
              in
              Ok (length + 4)
        else Ok 4
      in
      match target with
      | Error err -> Error err
      | Ok target ->
          if String.length reader.frame < target
             && reader.pending <> ""
          then begin
            let take =
              min
                (target - String.length reader.frame)
                (String.length reader.pending)
            in
            reader.frame <-
              reader.frame ^ String.sub reader.pending 0 take;
            reader.pending <-
              String.sub reader.pending take
                (String.length reader.pending - take);
            drain acc
          end
          else if String.length reader.frame >= target then
            match decode_frame reader.frame with
            | Ok (Some message) ->
                reader.frame <- "";
                drain (message :: acc)
            | Ok None -> Ok (List.rev acc)
            | Error err -> Error err
          else Ok (List.rev acc)
    in
    drain []
  end

(* ---------- helper_exit.rs ---------- *)

type helper_exit_stage =
  | Control_read
  | Control_queue
  | Parent_gone
  | Runtime_stage
  | Transport_stage
  | Open_devices_stage
  | Audio_ingress
  | Audio_service
  | Inspect_audio_stage
  | Audio_controls_stage
  | Reply
  | Shutdown_stage
  | Control_sequence
  | Playout
  | Render
  | Capture
  | Device
  | Send_stage

let helper_exit_code = function
  | Control_read -> 20
  | Control_queue -> 21
  | Parent_gone -> 22
  | Runtime_stage -> 23
  | Transport_stage -> 24
  | Open_devices_stage -> 25
  | Audio_ingress -> 26
  | Audio_service -> 27
  | Inspect_audio_stage -> 28
  | Audio_controls_stage -> 29
  | Reply -> 30
  | Shutdown_stage -> 31
  | Control_sequence -> 32
  | Playout -> 33
  | Render -> 35
  | Capture -> 36
  | Device -> 37
  | Send_stage -> 39

let helper_exit_stage_of_code = function
  | 20 -> Some Control_read
  | 21 -> Some Control_queue
  | 22 -> Some Parent_gone
  | 23 -> Some Runtime_stage
  | 24 -> Some Transport_stage
  | 25 -> Some Open_devices_stage
  | 26 -> Some Audio_ingress
  | 27 -> Some Audio_service
  | 28 -> Some Inspect_audio_stage
  | 29 -> Some Audio_controls_stage
  | 30 -> Some Reply
  | 31 -> Some Shutdown_stage
  | 32 -> Some Control_sequence
  | 33 -> Some Playout
  | 35 -> Some Render
  | 36 -> Some Capture
  | 37 -> Some Device
  | 39 -> Some Send_stage
  | _ -> None

(* ---------- client.rs ---------- *)

let deadline_secs = 5.0
let runtime_initialization_deadline_secs = 30.0
let transport_deadline_secs = 20.0
let helper_protocol_version = 1

type connection_error =
  | Voice_in_use
  | Negotiation_timed_out
  | Failed
  | Helper_startup
  | Runtime_initialization
  | Transport_error_kind
  | Audio_devices
  | Audio_controls_error
  | Audio_session
  | Shutdown_error

let connection_error_to_string = function
  | Voice_in_use ->
      "timed out waiting for voice in another terminal to stop. Try again."
  | Negotiation_timed_out -> "voice negotiation timed out"
  | Failed -> "voice connection failed"
  | Helper_startup -> "voice helper could not start"
  | Runtime_initialization -> "voice audio runtime could not initialize"
  | Transport_error_kind -> "voice transport could not connect"
  | Audio_devices ->
      "voice audio devices could not open; check microphone and speaker \
       setup"
  | Audio_controls_error -> "voice audio controls failed"
  | Audio_session -> "voice audio session stopped unexpectedly"
  | Shutdown_error -> "voice helper could not shut down cleanly"

(* child_environment: allowlist (case-insensitive key match,
   original spelling kept) + RUNTIME_ENVIRONMENT appended. *)
let child_environment_allowlist =
  [
    "SYSTEMROOT"; "WINDIR"; "HOME"; "USERPROFILE"; "LOCALAPPDATA";
    "APPDATA"; "TEMP"; "TMP"; "TMPDIR"; "XDG_RUNTIME_DIR"; "PULSE_SERVER";
    "PULSE_COOKIE"; "PIPEWIRE_REMOTE"; "DBUS_SESSION_BUS_ADDRESS";
    "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY"; "NO_PROXY"; "SSL_CERT_FILE";
    "SSL_CERT_DIR"; "REQUESTS_CA_BUNDLE"; "CURL_CA_BUNDLE";
  ]

(* OsString into_string: non-UTF-8 keys/values are dropped;
   HashMap collect keeps the last value per exact key. *)
let utf8_valid value =
  let len = String.length value in
  let cont i = i < len && Char.code value.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i >= len then true
    else
      let c = Char.code value.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont (i + 1) && go (i + 2)
      else if c = 0xe0 then
        i + 1 < len
        && Char.code value.[i + 1] >= 0xa0
        && Char.code value.[i + 1] <= 0xbf
        && cont (i + 2) && go (i + 3)
      else if c >= 0xe1 && c <= 0xec then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xed then
        i + 1 < len
        && Char.code value.[i + 1] >= 0x80
        && Char.code value.[i + 1] <= 0x9f
        && cont (i + 2) && go (i + 3)
      else if c >= 0xee && c <= 0xef then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xf0 then
        i + 1 < len
        && Char.code value.[i + 1] >= 0x90
        && Char.code value.[i + 1] <= 0xbf
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xf1 && c <= 0xf3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xf4 then
        i + 1 < len
        && Char.code value.[i + 1] >= 0x80
        && Char.code value.[i + 1] <= 0x8f
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

let child_environment vars =
  let admitted =
    List.filter
      (fun (key, value) ->
        utf8_valid key && utf8_valid value
        && List.mem (String.uppercase_ascii key)
             child_environment_allowlist)
      vars
  in
  List.fold_left
    (fun acc (key, value) ->
      List.filter (fun (k, _) -> k <> key) acc @ [ (key, value) ])
    [] (admitted @ runtime_environment)

(* Helper resolution: only the installed helper inside the
   physical package (canonical path must equal the joined path). *)
let helper_relative_path = "codex-resources/voice/bin/codex-voice-host"

let helper_path_accepted ~joined ~canonical = joined = canonical

(* Exchange expectations (request -> required response, budget). *)
type exchange_spec = {
  request : message;
  expected : message option;
  budget_secs : float;
  unexpected_message : string;
}

let hello_exchange build_commit =
  {
    request =
      Hello { protocol = helper_protocol_version; build_commit };
    expected = Some Ready;
    budget_secs = runtime_initialization_deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let initialize_runtime_exchange =
  {
    request = Initialize_runtime;
    expected = Some Runtime_ready;
    budget_secs = runtime_initialization_deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let claim_voice_exchange lock_path =
  {
    request = Claim_voice { lock_path };
    expected = Some Voice_claimed;
    budget_secs = deadline_secs;
    unexpected_message = "unexpected voice claim response";
  }

let start_transport_exchange =
  {
    request = Start_transport;
    expected = None (* Offer { sdp } *);
    budget_secs = transport_deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let apply_answer_exchange sdp bootstrap =
  {
    request = Apply_answer { sdp; bootstrap };
    expected = Some Transport_ready;
    budget_secs = transport_deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let open_devices_exchange selection =
  {
    request = Open_devices selection;
    expected = Some Devices_opened;
    budget_secs = deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let set_audio_controls_exchange controls =
  {
    request = Set_audio_controls controls;
    expected = Some Audio_controls_applied;
    budget_secs = deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

let close_exchange =
  {
    request = Close;
    expected = Some Closed;
    budget_secs = deadline_secs;
    unexpected_message = "unexpected voice helper response";
  }

(* apply_answer_message: TransportTimedOut terminates the helper
   and waits for exit; a lost exit notification or failed
   cleanup is not retryable -- both surface as the negotiation
   timeout only after clean exit. *)
type apply_answer_outcome =
  | Answer_applied
  | Answer_negotiation_timed_out
  | Answer_unexpected_response

let apply_answer_outcome = function
  | Transport_ready -> Answer_applied
  | Transport_timed_out -> Answer_negotiation_timed_out
  | _ -> Answer_unexpected_response

(* start_transport claim: a claim timeout is VoiceInUse, other
   errors pass through, a wrong message is a protocol error. *)
type claim_outcome =
  | Claim_ok
  | Claim_voice_in_use
  | Claim_unexpected
  | Claim_failed of string

let claim_outcome_of_response = function
  | Ok Voice_claimed -> Claim_ok
  | Ok _ -> Claim_unexpected
  | Error `Timeout -> Claim_voice_in_use
  | Error (`Other message) -> Claim_failed message

(* close: exchange failure terminates the helper; exit status
   must be observed and zero. *)
let close_outcome ~exchange_ok ~exit_code =
  match exit_code with
  | None -> Error "voice helper exit status unavailable"
  | Some code ->
      if not exchange_ok then Error "unexpected voice helper response"
      else if code <> 0 then Error "voice helper failed during shutdown"
      else Ok ()

(* ---------- session.rs ---------- *)

let startup_wait_secs = 95.0
let answer_wait_secs = 40.0
let command_channel_capacity = 8
let audio_poll_interval_ms = 50

(* package_has_runtime (Linux): helper + gstreamer runtime. *)
let package_runtime_files =
  ("bin/codex-voice-host", "lib/libgstreamer-1.0.so.0")

let is_supported_os = function
  | "macos" | "linux" -> true
  | _ -> false

(* Startup sequence: claim call lock, connect helper (Hello),
   initialize runtime, start transport (offer). Failures map to
   stage errors; a ConnectionError passes through unchanged. *)
type startup_stage =
  | Stage_claim
  | Stage_connect
  | Stage_initialize
  | Stage_start_transport
  | Stage_apply_answer
  | Stage_open_devices
  | Stage_startup_controls
  | Stage_controls
  | Stage_inspect
  | Stage_close

let startup_stage_error = function
  | Stage_claim -> Transport_error_kind
  | Stage_connect -> Helper_startup
  | Stage_initialize -> Runtime_initialization
  | Stage_start_transport -> Transport_error_kind
  | Stage_apply_answer -> Transport_error_kind
  | Stage_open_devices -> Audio_devices
  | Stage_startup_controls | Stage_controls -> Audio_controls_error
  | Stage_inspect -> Audio_session
  | Stage_close -> Shutdown_error

(* report_failure kind classification for diagnostics. *)
let failure_kind ~is_timeout ~io_kind =
  if is_timeout then "timeout"
  else
    match io_kind with
    | Some ("UnexpectedEof" | "BrokenPipe" | "ConnectionReset") -> "closed"
    | Some "InvalidData" -> "protocol"
    | Some _ -> "io"
    | None -> "other"

(* Session actor command handling decisions. *)
type session_command =
  | Command_answer
  | Command_controls of audio_controls
  | Command_channel_closed

type session_action =
  | Run_answer_startup
  | Apply_controls
  | Ignore_controls_before_connect
  | Fail_answer_already_applied
  | Close_host

let session_action ~connected = function
  | Command_answer when not connected -> Run_answer_startup
  | Command_answer -> Fail_answer_already_applied
  | Command_controls _ when connected -> Apply_controls
  | Command_controls _ -> Ignore_controls_before_connect
  | Command_channel_closed -> Close_host

let answer_already_applied_error = "voice answer already applied"
let control_channel_unavailable_error = "voice control channel unavailable"
let control_channel_unavailable_message = "Voice control channel unavailable."
let startup_cancelled_error = "voice startup cancelled"
let startup_failed_error = "voice startup failed"
let package_unavailable_error = "voice package unavailable"
let startup_control_sequence_error = "voice startup control sequence invalid"
let startup_controls_overloaded_error = "voice startup controls overloaded"

(* startup_controls: drain queued Controls commands (bounded by
   channel capacity) before dispatching the snapshot; an Answer
   or disconnect in the queue invalidates the sequence. *)
type queued_command = Queued_controls | Queued_answer | Queued_disconnected

let startup_controls_decision ~capacity queued =
  let rec go n = function
    | [] -> Ok ()
    | _ when n >= capacity -> Error startup_controls_overloaded_error
    | Queued_controls :: rest -> go (n + 1) rest
    | (Queued_answer | Queued_disconnected) :: _ ->
        Error startup_control_sequence_error
  in
  go 0 queued

(* ---------- voice_call.rs ---------- *)

let voice_call_poll_ms = 200
let voice_call_claim_timeout_secs = 5.0

(* Lock paths derive from the media path by extension swap. *)
let voice_lock_paths media_path =
  (* Path::with_extension: a leading-dot file name has no
     extension to swap (append instead); "."/".."/trailing
     slash have no file name and pass through unchanged. *)
  let base_start =
    match String.rindex_opt media_path '/' with
    | Some slash -> slash + 1
    | None -> 0
  in
  let base =
    String.sub media_path base_start
      (String.length media_path - base_start)
  in
  let swap ext =
    if base = "" || base = "." || base = ".." then media_path
    else
      match String.rindex_opt media_path '.' with
      | Some i when i > base_start ->
          String.sub media_path 0 i ^ ext
      | _ -> media_path ^ ext
  in
  (swap ".call", swap ".request")

let open_voice_lock_check path =
  if path = "" || path.[0] <> '/' then
    Error "voice lock path must be absolute"
  else Ok ()
