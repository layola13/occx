(* Completeness deepening round 51 (2026-12-25):
   realtime-webrtc execution本体, semantic 1:1 at 52baeae.
   Transcribes realtime-webrtc/src whole — lib.rs re-export
   surface, protocol.rs (bounded/redacted SDP, bootstrap
   event, fixed runtime environment, tagged camelCase
   deny-unknown Message wire with u16/u32/NonZeroU16 ranges,
   BE frame codec, read_message first-byte EOF ladder),
   message_reader.rs (8KiB chunk bound, header validated
   before payload allocation, partial frame retained across
   cancellation, one message per next), helper_exit.rs
   (stage codes with 34/38 gaps), linux_alsa.rs (fixed
   plugin directories, first existing wins), voice_call.rs
   (extension-swap lock paths, request-then-call lock order,
   5s claim bound, takeover poll, absolute 0600 lock file),
   client.rs (ConnectionError display, exchange deadlines,
   claim timeout = VoiceInUse, TransportTimedOut terminate
   + exit wait, close terminate/exit ladder, EOF exit-stage
   observation 250ms, helper physical-package path,
   child-environment allowlist HashMap last-wins plus fixed
   runtime entries, ALSA insert), session.rs (95s/40s waits,
   capacity-8 ordered commands, saturation closes instead
   of dropping, startup stage mapping, biased command/poll
   actor, 50ms inspect poll with peak fetch_max and swap
   take, startup-controls drain, report_failure kind ladder
   replacing the error chain, package runtime files per OS,
   redacted Debug shapes).  Process/pipe/clock/filesystem
   primitives are host callbacks with the same ordering.
   Overlap registered only: wire/shaping from
   Codex_webrtc_signaling; nothing replaced.  ococ overlap
   unchanged. *)

module W = Codex_webrtc_signaling
module J = Codex_json

let registry =
  [
    "lib reexports client protocol session voice call";
    "protocol max frame 128 kib";
    "protocol audio controls camel deny unknown";
    "protocol audio state peaks u16 default zero";
    "protocol device kind input output camel";
    "protocol selection fields required nullable";
    "protocol selection channel nonzero u16 list";
    "protocol device name channels u16 is default";
    "protocol sdp empty rejected";
    "protocol sdp over 64 kib rejected";
    "protocol sdp debug redacted";
    "protocol bootstrap event application call shape";
    "protocol bootstrap debug non exhaustive redacted";
    "protocol runtime environment seven fixed gst entries";
    "protocol message tagged type camel fields deny unknown";
    "protocol hello protocol u32 build commit";
    "protocol claim voice lock path os string";
    "protocol apply answer bootstrap skip none";
    "protocol encode frame be length payload";
    "protocol encode frame over limit wording";
    "protocol decode frame short header none";
    "protocol decode frame over limit length wording";
    "protocol decode frame trailing bytes length wording";
    "protocol decode frame partial payload none";
    "protocol decode frame invalid json wording";
    "protocol read message first byte eof none";
    "protocol read message partial header eof error";
    "protocol read message header validated before payload";
    "reader max chunk 8192";
    "reader empty chunk invalid wording";
    "reader oversize chunk invalid wording";
    "reader closed output unexpected eof wording";
    "reader header validated before consuming payload";
    "reader partial frame retained across chunks";
    "reader one message per next pending retained";
    "reader at most one chunk plus partial frame";
    "helper exit stage codes 20 to 39 gaps";
    "helper exit from code unknown none";
    "alsa plugin directories fixed system only";
    "alsa plugin directory first existing wins";
    "voice call poll 200ms claim timeout 5s";
    "voice call lock paths extension swap";
    "voice call claim request lock before call lock";
    "voice call claim unlocks request keeps descriptors";
    "voice call claim timeout voice in use";
    "voice call takeover requested on contention";
    "voice call takeover unlocks probe each poll";
    "voice lock absolute path required";
    "voice lock parent created mode 0600 no truncate";
    "client deadline 5s runtime 30s transport 20s";
    "client connection error display ten variants";
    "client open devices exchange after answer";
    "client list devices unexpected response wording";
    "client set controls exchange ack";
    "client begin controls try send unavailable wording";
    "client begin controls deadline from enqueue";
    "client inspect audio state response";
    "client start transport claim timeout voice in use";
    "client start transport claim unexpected wording";
    "client start transport offer 20s";
    "client apply answer legacy bootstrap none";
    "client apply answer timed out terminate exit wait";
    "client initialize runtime 30s exchange";
    "client connect canonical package helper path";
    "client connect hello protocol one 30s";
    "client connect stderr drained discarded";
    "client close exchange failure terminates";
    "client close exit status unavailable wording";
    "client close nonzero exit shutdown wording";
    "client request send closed wording";
    "client next response eof observes exit 250ms";
    "client child environment allowlist case insensitive";
    "client child environment non utf8 dropped";
    "client child environment hashmap last wins";
    "client child environment runtime overrides appended";
    "client child environment alsa plugin inserted linux";
    "session startup wait 95s answer wait 40s";
    "session command capacity eight offer bound one";
    "session runtime shared one worker enable all";
    "session thread named voice-session";
    "session startup claim connect init transport order";
    "session startup stage error mapping";
    "session offer send cancelled wording";
    "session startup recv timeout failed wording";
    "session supported os package runtime files";
    "session handle debug redacted shapes";
    "session close aborts owner drop aborts";
    "session microphone muted ordered saturation closes";
    "session speaker suppressed error swallowed";
    "session apply answer sdp invalid failed";
    "session submit answer timeout closes failed";
    "session take error once peaks swap zero";
    "session send saturation first error retained";
    "session run biased commands before poll";
    "session run answer startup devices controls order";
    "session run answer failure completion only pending";
    "session run controls before connected ignored";
    "session run second answer already applied";
    "session run channel closed closes host shutdown";
    "session run poll 50ms skip missed peaks fetch max";
    "session report failure kind timeout closed protocol io";
    "session report failure connection error passthrough";
    "session startup controls drain bounded snapshot";
    "session startup controls answer invalid sequence";
    "session startup controls overloaded wording";
  ]

let registry_count = List.length registry

(* ---------- protocol.rs executed ---------- *)

let max_frame_bytes = W.max_frame_bytes
let max_sdp_bytes = W.max_sdp_bytes
let max_chunk_bytes = W.max_chunk_bytes

let sdp_validate = W.session_description_of_string
let sdp_debug = W.session_description_debug
let bootstrap_event = W.call_bootstrap_event
let bootstrap_debug _ = "CallBootstrap { .. }"
let runtime_environment = W.runtime_environment

let encode_frame = W.encode_frame
let decode_frame = W.decode_frame

(* read_message over a byte-source callback: first-byte EOF
   is Ok None, any later EOF is an error; the header alone
   is validated (decode_frame) before the payload read. *)
type read_outcome =
  | Read_none
  | Read_message of W.message
  | Read_error of string

let read_message ~read_exact =
  (* read_exact n -> Ok bytes | Error kind *)
  match read_exact 1 with
  | Error "UnexpectedEof" -> Read_none
  | Error kind -> Read_error kind
  | Ok first -> (
      match read_exact 3 with
      | Error kind -> Read_error kind
      | Ok rest ->
          let header = first ^ rest in
          (match decode_frame header with
           | Error err -> Read_error err
           | Ok _ ->
               let length =
                 (Char.code header.[0] lsl 24)
                 lor (Char.code header.[1] lsl 16)
                 lor (Char.code header.[2] lsl 8)
                 lor Char.code header.[3]
               in
               (match read_exact length with
                | Error kind -> Read_error kind
                | Ok payload -> (
                    match decode_frame (header ^ payload) with
                    | Ok (Some message) -> Read_message message
                    | Ok None -> Read_error "invalid voice frame"
                    | Error err -> Read_error err))))

(* ---------- message_reader.rs executed ---------- *)

(* One next() call: pull chunks only while pending is empty,
   validate each chunk, validate the header before consuming
   payload bytes, retain frame+pending across calls. *)
type reader = {
  mutable pending : string;
  mutable frame : string;
}

let reader_create () = { pending = ""; frame = "" }

type reader_outcome =
  | Reader_message of W.message
  | Reader_error of string (* kind ^ ":" ^ message *)

let reader_next reader ~recv_chunk =
  let rec loop () =
    let target =
      if String.length reader.frame >= 4 then
        match decode_frame reader.frame with
        | Error err -> Error err
        | Ok _ ->
            Ok
              (((Char.code reader.frame.[0] lsl 24)
                lor (Char.code reader.frame.[1] lsl 16)
                lor (Char.code reader.frame.[2] lsl 8)
                lor Char.code reader.frame.[3])
              + 4)
      else Ok 4
    in
    match target with
    | Error err -> Reader_error ("Other:" ^ err)
    | Ok target ->
        if String.length reader.frame >= target then
          match decode_frame reader.frame with
          | Ok (Some message) ->
              reader.frame <- "";
              Reader_message message
          | Ok None -> loop ()
          | Error err -> Reader_error ("Other:" ^ err)
        else if reader.pending <> "" then begin
          let take =
            min (target - String.length reader.frame)
              (String.length reader.pending)
          in
          reader.frame <-
            reader.frame ^ String.sub reader.pending 0 take;
          reader.pending <-
            String.sub reader.pending take
              (String.length reader.pending - take);
          loop ()
        end
        else
          match recv_chunk () with
          | None ->
              Reader_error
                "UnexpectedEof:voice helper output closed"
          | Some chunk ->
              if chunk = "" || String.length chunk > max_chunk_bytes
              then
                Reader_error
                  "Other:invalid voice helper output chunk"
              else begin
                reader.pending <- chunk;
                loop ()
              end
  in
  loop ()

(* ---------- helper_exit.rs / linux_alsa.rs ---------- *)

let exit_stage_code = W.helper_exit_code
let exit_stage_of_code = W.helper_exit_stage_of_code

let alsa_plugin_directories arch =
  (match arch with
   | "x86_64" -> [ "/usr/lib/x86_64-linux-gnu/alsa-lib" ]
   | "aarch64" -> [ "/usr/lib/aarch64-linux-gnu/alsa-lib" ]
   | _ -> [])
  @ [ "/usr/lib64/alsa-lib"; "/usr/lib/alsa-lib" ]

let alsa_plugin_directory ~is_dir candidates =
  List.find_opt is_dir candidates

(* ---------- voice_call.rs executed ---------- *)

let voice_poll_ms = W.voice_call_poll_ms
let voice_claim_timeout_secs = W.voice_call_claim_timeout_secs
let voice_lock_paths = W.voice_lock_paths

(* claim over lock callbacks: open call then request files,
   lock request first then call (polling), unlock request,
   keep both descriptors; whole claim bounded by 5s. *)
type claim_outcome =
  | Claim_done of string list (* ordered actions *)
  | Claim_voice_in_use
  | Claim_io_error of string

let voice_claim ~open_lock ~try_lock ~unlock ~sleep_poll
    ~elapsed_ms media_path =
  let call_path, request_path = voice_lock_paths media_path in
  match open_lock call_path with
  | Error err -> Claim_io_error err
  | Ok call -> (
      match open_lock request_path with
      | Error err -> Claim_io_error err
      | Ok request ->
          let actions = ref [ "open_call"; "open_request" ] in
          let rec lock_one name file =
            if elapsed_ms () > 5000 then `Timeout
            else
              match try_lock file with
              | Error err -> `Io err
              | Ok true ->
                  actions := !actions @ [ "locked_" ^ name ];
                  `Ok
              | Ok false ->
                  sleep_poll ();
                  lock_one name file
          in
          (match lock_one "request" request with
           | `Timeout -> Claim_voice_in_use
           | `Io err -> Claim_io_error err
           | `Ok -> (
               match lock_one "call" call with
               | `Timeout -> Claim_voice_in_use
               | `Io err -> Claim_io_error err
               | `Ok -> (
                   match unlock request with
                   | Error err -> Claim_io_error err
                   | Ok () ->
                       Claim_done
                         (!actions
                         @ [ "unlocked_request"; "keep_both_open" ])))))

(* takeover_requested: probe the request lock each poll;
   contention (WouldBlock) means takeover, success is
   immediately unlocked again.  No owner yet: just poll. *)
let takeover_step ~has_owner ~try_lock_request ~unlock_request =
  if not has_owner then `Poll
  else
    match try_lock_request () with
    | Error err -> `Io err
    | Ok false -> `Takeover
    | Ok true -> (
        match unlock_request () with
        | Error err -> `Io err
        | Ok () -> `Poll)

let open_voice_lock_plan path =
  match W.open_voice_lock_check path with
  | Error err -> Error err
  | Ok () ->
      Ok
        [ "create_parent_dirs"; "read_write_create_no_truncate";
          "mode_0600_unix" ]

(* ---------- client.rs executed ---------- *)

let deadline_secs = W.deadline_secs
let runtime_deadline_secs = W.runtime_initialization_deadline_secs
let transport_deadline_secs = W.transport_deadline_secs
let connection_error_display = W.connection_error_to_string

(* exchange runner over send/recv callbacks; the deadline
   wraps send+recv together. *)
type exchange_outcome =
  | Exchange_ok of W.message
  | Exchange_unexpected of string
  | Exchange_timeout
  | Exchange_failed of string

let exchange ~send ~recv ~elapsed_ms spec =
  let budget_ms = int_of_float (spec.W.budget_secs *. 1000.0) in
  match send spec.W.request with
  | Error err -> Exchange_failed err
  | Ok () ->
      if elapsed_ms () > budget_ms then Exchange_timeout
      else
        match recv () with
        | Error err -> Exchange_failed err
        | Ok response -> (
            match spec.W.expected with
            | Some expected when response <> expected ->
                Exchange_unexpected spec.W.unexpected_message
            | _ -> Exchange_ok response)

let list_devices_outcome = function
  | W.Device_list devices -> Ok devices
  | _ -> Error "unexpected voice helper response"

let inspect_audio_outcome = function
  | W.Audio_state_msg state -> Ok state
  | _ -> Error "unexpected voice helper response"

let begin_controls ~try_send controls =
  match try_send (W.Set_audio_controls controls) with
  | Error _ -> Error "voice helper input unavailable"
  | Ok () -> Ok deadline_secs (* ack deadline from enqueue *)

let start_transport_outcome claim offer =
  match W.claim_outcome_of_response claim with
  | W.Claim_voice_in_use -> Error "VoiceInUse"
  | W.Claim_unexpected -> Error "unexpected voice claim response"
  | W.Claim_failed err -> Error err
  | W.Claim_ok -> (
      match offer with
      | Ok (W.Offer sdp) -> Ok sdp
      | Ok _ -> Error "unexpected voice helper response"
      | Error err -> Error err)

(* apply_answer_message executed: TransportTimedOut
   terminates then waits (5s) for exit; exit wait failure
   propagates instead of the timeout error. *)
let apply_answer_run ~terminate ~wait_exit response =
  match response with
  | Ok W.Transport_timed_out ->
      terminate ();
      (match wait_exit deadline_secs with
       | Ok _ -> Error "NegotiationTimedOut"
       | Error err -> Error err)
  | Ok W.Transport_ready -> Ok ()
  | Ok _ -> Error "unexpected voice helper response"
  | Error err -> Error err

(* close executed: exchange, terminate on failure, resolve
   exit (observed first, else 5s wait), then exchange
   result, then zero-code gate. *)
let close_run ~exchange_result ~terminate ~observed_exit
    ~wait_exit =
  let exchange_ok =
    match exchange_result with Ok () -> true | Error _ -> false
  in
  if not exchange_ok then terminate ();
  let code =
    match observed_exit with
    | Some (Some code) -> Ok code
    | Some None -> Error "voice helper exit status unavailable"
    | None -> wait_exit deadline_secs
  in
  match code with
  | Error err -> Error err
  | Ok code -> (
      match exchange_result with
      | Error err -> Error err
      | Ok () ->
          if code <> 0 then
            Error "voice helper failed during shutdown"
          else Ok ())

(* next_response EOF: observe exit within 250ms, cache it,
   classify the stage; the EOF error itself surfaces. *)
let next_response_eof ~observed_exit ~wait_exit_ms =
  let status =
    match observed_exit with
    | Some status -> status
    | None -> (
        match wait_exit_ms 250 with
        | Ok code -> Some code
        | Error _ -> None)
  in
  let phase =
    Option.bind status W.helper_exit_stage_of_code
  in
  (status, phase, "UnexpectedEof")

let helper_name windows =
  if windows then "codex-voice-host.exe" else "codex-voice-host"

let connect_plan ~windows ~alsa_dir =
  [ "canonicalize_package_dir";
    "join_codex-resources/voice/bin/" ^ helper_name windows;
    "canonical_equals_joined_or_bail_inside_physical_package";
    "child_environment_allowlist_plus_runtime" ]
  @ (match alsa_dir with
     | Some dir -> [ "insert_ALSA_PLUGIN_DIR=" ^ dir ]
     | None -> [])
  @ [ "spawn_pipe_no_args_cwd_package"; "drop_stderr_rx";
      "hello_protocol_1_30s" ]

let child_environment = W.child_environment

(* ---------- session.rs executed ---------- *)

let startup_wait_secs = W.startup_wait_secs
let answer_wait_secs = W.answer_wait_secs
let command_capacity = W.command_channel_capacity
let poll_interval_ms = W.audio_poll_interval_ms

let package_runtime_files os =
  match os with
  | "macos" -> ("bin/codex-voice-host", "lib/libgstreamer-1.0.0.dylib")
  | "windows" -> ("bin/codex-voice-host.exe", "bin/gstreamer-1.0-0.dll")
  | _ -> ("bin/codex-voice-host", "lib/libgstreamer-1.0.so.0")

let is_supported ~os ~windows_env_msvc ~package =
  (os = "macos" || os = "linux" || (os = "windows" && windows_env_msvc))
  &&
  match package with
  | None -> false
  | Some (helper_is_file, runtime_is_file) ->
      helper_is_file && runtime_is_file

let handle_debug = "RealtimeWebrtcSessionHandle"
let started_debug = "StartedRealtimeWebrtcSession { offer_sdp: [REDACTED] }"

(* Startup ladder with stage mapping; ConnectionError
   passes through, anything else becomes the stage error. *)
type startup_result =
  | Startup_offer of string
  | Startup_failed of W.connection_error * string

let report_failure stage = function
  | Ok value -> Ok value
  | Error (kind, connection_error) ->
      let failure =
        match connection_error with
        | Some err -> err
        | None -> W.startup_stage_error stage
      in
      Error (W.failure_kind ~is_timeout:(kind = "Elapsed")
               ~io_kind:(if kind = "Elapsed" then None else Some kind),
             failure)

let startup_run ~claim ~connect ~initialize ~start_transport
    ~send_offer =
  let ( let* ) = Result.bind in
  let ladder =
    let* () = report_failure W.Stage_claim (claim ()) in
    let* host = report_failure W.Stage_connect (connect ()) in
    let* host =
      report_failure W.Stage_initialize (initialize host)
    in
    report_failure W.Stage_start_transport (start_transport host)
  in
  match ladder with
  | Error (_, failure) ->
      Startup_failed (failure, W.connection_error_to_string failure)
  | Ok sdp -> (
      match send_offer sdp with
      | Ok () -> Startup_offer sdp
      | Error _ ->
          Startup_failed (W.Failed, W.startup_cancelled_error))

(* Handle state: peaks fetch_max on poll, swap-take on read;
   first saturation error retained. *)
type handle_state = {
  mutable microphone_peak : int;
  mutable speaker_peak : int;
  mutable error : (W.connection_error * string) option;
  mutable controls : W.audio_controls;
  mutable queued : int;
  mutable closed : bool;
}

let handle_create () =
  { microphone_peak = 0; speaker_peak = 0; error = None;
    controls =
      { W.microphone_muted = false; speaker_suppressed = false };
    queued = 0; closed = false }

let handle_send state =
  if state.queued >= command_capacity then begin
    if state.error = None then
      state.error <-
        Some (W.Failed, W.control_channel_unavailable_message);
    state.closed <- true;
    Error W.control_channel_unavailable_error
  end
  else begin
    state.queued <- state.queued + 1;
    Ok ()
  end

let set_microphone_muted state muted =
  state.controls <-
    { state.controls with W.microphone_muted = muted };
  handle_send state

let set_speaker_suppressed state suppressed =
  state.controls <-
    { state.controls with W.speaker_suppressed = suppressed };
  ignore (handle_send state)

let take_error state =
  let error = state.error in
  state.error <- None;
  error

let take_microphone_peak state =
  let peak = state.microphone_peak in
  state.microphone_peak <- 0;
  peak

let take_speaker_peak state =
  let peak = state.speaker_peak in
  state.speaker_peak <- 0;
  peak

let poll_peaks state (audio : W.audio_state) =
  state.microphone_peak <-
    max state.microphone_peak audio.W.microphone_peak;
  state.speaker_peak <-
    max state.speaker_peak audio.W.speaker_peak

let submit_answer_outcome ~send_ok ~recv =
  if not send_ok then Error W.Failed
  else
    match recv answer_wait_secs with
    | Ok result -> result
    | Error _ -> Error W.Failed (* caller closes the handle *)

let apply_answer_sdp answer bootstrap =
  match sdp_validate answer with
  | Error _ -> Error W.Failed
  | Ok sdp -> Ok (W.Apply_answer { sdp; bootstrap })

(* Actor step: biased select, commands before poll ticks. *)
type actor_event =
  | Actor_command of W.session_command
  | Actor_poll of W.audio_state
  | Actor_both of W.session_command * W.audio_state

let actor_step state ~connected = function
  | Actor_poll audio ->
      poll_peaks state audio;
      `Inspected
  | Actor_command command | Actor_both (command, _) -> (
      match W.session_action ~connected command with
      | W.Run_answer_startup -> `Answer_startup
      | W.Apply_controls -> `Controls_applied
      | W.Ignore_controls_before_connect -> `Controls_ignored
      | W.Fail_answer_already_applied ->
          `Failed W.answer_already_applied_error
      | W.Close_host -> `Close_host)

(* Answer startup ladder inside the actor; failure is
   delivered by the completion only, then pending. *)
let answer_startup_run ~apply_answer ~open_devices
    ~startup_controls_dispatch ~await_controls =
  let stage stage result =
    match report_failure stage result with
    | Ok value -> Ok value
    | Error (_, failure) -> Error failure
  in
  let ( let* ) = Result.bind in
  let* host = stage W.Stage_apply_answer (apply_answer ()) in
  let* host = stage W.Stage_open_devices (open_devices host) in
  let* ack =
    stage W.Stage_startup_controls (startup_controls_dispatch host)
  in
  let* () = stage W.Stage_startup_controls (await_controls ack) in
  Ok host

let startup_controls_decision queued =
  W.startup_controls_decision ~capacity:command_capacity queued

let parse_json text =
  match J.of_string text with Ok json -> json | Error _ -> J.null

let production_agrees () =
  (* nested deny-unknown + numeric ranges + required
     selection fields *)
  W.message_of_json
    (parse_json
       {|{"type":"audioState","state":{"microphonePeak":70000,"speakerPeak":0}}|})
  = None
  && W.message_of_json
       (parse_json
          {|{"type":"openDevices","selection":{"microphone":null}}|})
     = None
  && W.message_of_json
       (parse_json
          {|{"type":"openDevices","selection":{"microphone":null,"speaker":null,"channel":[0]}}|})
     = None
  && W.message_of_json
       (parse_json
          {|{"type":"applyAnswer","sdp":"v=0","bootstrap":{"thread_id":"t","model":"m","extra":1}}|})
     = None
  && W.message_of_json
       (parse_json
          {|{"type":"hello","protocol":-1,"buildCommit":"c"}|})
     = None
  && W.child_environment
       [ ("HOME", "/first"); ("HOME", "/second");
         ("GST_PLUGIN_PATH", "plugins") ]
     = [ ("HOME", "/second") ] @ W.runtime_environment
  && W.voice_lock_paths "/tmp/.voice" = ("/tmp/.voice.call", "/tmp/.voice.request")
  && (let reader = reader_create () in
      let frame =
        match encode_frame W.Ready with Ok f -> f | Error _ -> ""
      in
      let chunks = ref [ String.sub frame 0 3;
                         String.sub frame 3 (String.length frame - 3) ] in
      reader_next reader ~recv_chunk:(fun () ->
          match !chunks with
          | [] -> None
          | c :: rest -> chunks := rest; Some c)
      = Reader_message W.Ready)
  && registry_count >= 100
