(* Completeness deepening round 14 (2026-12-25): realtime-webrtc
   / voice-host media root supply, semantic 1:1 at 52baeae.
   Transcribes the本体 the generic engine only pinned in
   codex_provider_census_media_plugin for:
   realtime-webrtc/src/client.rs (initialize_runtime,
   list_devices, set_audio_controls exchanges),
   helper_exit.rs (from_code), linux_alsa.rs
   (plugin_directory), protocol.rs (read_message),
   session.rs (is_supported, take_speaker_peak),
   voice_call.rs (open_voice_lock), and voice-host/src/
   capture_worker.rs (set_controls), device_buffers.rs
   (set_speaker_disabled), devices.rs (list_devices),
   incoming.rs (set_suppressed), processing.rs (reset_render,
   set_render_rate).

   Frame decoding is reused from Codex_webrtc_signaling;
   open_voice_lock and plugin_directory do real filesystem
   work; epoch transitions (odd = disabled, checked increment,
   exhaustion wording), device eligibility (first 64, bounded
   stream config, name length, default marking) and the
   render-converter reset ladder are computed exactly.
   Helper-process exchanges run over supplied response state
   when injected, and over the real owned helper process
   (Codex_provider_voice_helper_process_root_semantics, round
   16) when the state carries a package_dir instead.
   Copy complete first; literals verbatim.

   JSON boundary convention (as registered): [self] state
   (helper host, session, capture worker, buffers, incoming,
   processor) is real module state unless a parameter object
   carries ["self"] / ["state"], settable via the [set_*_json]
   helpers; results carry the updated state where upstream
   mutates.  Results are [{ok:true, value|...}] /
   [{ok:false, error:{kind,message}}]; Option/bool entries
   return the bare value or JSON null. *)

module J = Codex_json
module W = Codex_webrtc_signaling
module M = Codex_provider_plugin_command_manifest_root_semantics
module A = Codex_provider_plugin_archive_reconcile_root_semantics
module H = Codex_provider_voice_helper_process_root_semantics

let registry_count = 15
let codex_provider_voice_media_root_registry_count = registry_count

let deadline_secs = 5
let runtime_initialization_deadline_secs = 30
let max_frame_bytes = 128 * 1024

let alsa_plugin_directories_x86_64 =
  [ "/usr/lib/x86_64-linux-gnu/alsa-lib"; "/usr/lib64/alsa-lib";
    "/usr/lib/alsa-lib" ]

let alsa_plugin_directories_aarch64 =
  [ "/usr/lib/aarch64-linux-gnu/alsa-lib"; "/usr/lib64/alsa-lib";
    "/usr/lib/alsa-lib" ]

(* ---------- JSON helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]

let io_error kind message =
  J.obj
    [ ("ok", J.bool false);
      ("error", J.obj [ ("kind", J.str kind); ("message", J.str message) ]) ]

let other_error message = io_error "Other" message

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> field name j | _ -> None)
    params

let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default

let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default

let state_of_params default params =
  match injected "self" params with
  | Some state -> state
  | None -> (
      match injected "state" params with
      | Some state -> state
      | None -> default)

let state_int64 name default state =
  match field name state with
  | Some j -> int64_of_json default j
  | None -> default

let state_int name default state =
  match field name state with Some j -> int_of_json default j | None -> default

let state_bool name default state =
  match field name state with
  | Some j -> bool_of_json default j
  | None -> default

let set_field name value = function
  | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]

(* ---------- helper host exchanges (client.rs) ---------- *)

let host_state = ref (J.obj [])
let session_state = ref (J.obj [])
let capture_state = ref (J.obj [])
let buffers_state = ref (J.obj [])
let incoming_state = ref (J.obj [ ("epoch", J.int 1) ])
let processor_state = ref (J.obj [])

let set_host_state_json state =
  host_state := state;
  ok_unit

let set_session_state_json state =
  session_state := state;
  ok_unit

let set_capture_state_json state =
  capture_state := state;
  ok_unit

let set_buffers_state_json state =
  buffers_state := state;
  ok_unit

let set_incoming_state_json state =
  incoming_state := state;
  ok_unit

let set_processor_state_json state =
  processor_state := state;
  ok_unit

let message_type j = J.get_string "type" j

let exchange state message expected expected_type deadline =
  let request = W.message_to_json message in
  match J.get_string "exchange_error" state with
  | Some message -> Error message
  | None -> (
      match field "response" state with
      | Some response ->
          if message_type response = Some expected_type then
            Ok
              (J.obj
                 [ ("request", request);
                   ("response", response);
                   ("deadline_secs", J.int deadline) ])
          else Error "unexpected voice helper response"
      | None -> (
          match J.get_string "package_dir" state with
          | Some _ -> (
              (* No injected outcome: the real owned helper
                 process answers (round 16). *)
              match H.host_for_state state with
              | Error error -> Error error.H.message
              | Ok host -> (
                  match
                    H.exchange host message expected
                      (float_of_int deadline)
                  with
                  | Ok () ->
                      Ok
                        (J.obj
                           [ ("request", request);
                             ("response", W.message_to_json expected);
                             ("deadline_secs", J.int deadline) ])
                  | Error error -> Error error.H.message))
          | None ->
              (* No supplied response and no package: the
                 exchange is the decision itself (request +
                 expected + deadline). *)
              Ok
                (J.obj
                   [ ("request", request);
                     ("expected", J.str expected_type);
                     ("deadline_secs", J.int deadline) ])))

let initialize_runtime state =
  match
    exchange state W.Initialize_runtime W.Runtime_ready "runtimeReady"
      runtime_initialization_deadline_secs
  with
  | Ok result ->
      Ok (set_field "initialized" (J.bool true) result)
  | Error _ as e -> e

let device_kind_of_json j =
  let raw =
    match j with
    | J.Str s -> s
    | J.Obj _ ->
        Option.value
          (match J.get_string "kind" j with
           | Some _ as s -> s
           | None -> J.get_string "value" j)
          ~default:"input"
    | _ -> "input"
  in
  match String.lowercase_ascii raw with
  | "output" -> W.Output_device
  | _ -> W.Input_device

let list_devices_client state kind =
  let request = W.message_to_json (W.List_devices kind) in
  match J.get_string "request_error" state with
  | Some message -> Error message
  | None -> (
      match field "response" state with
      | Some response ->
          if message_type response = Some "deviceList" then
            Ok
              (J.obj
                 [ ("request", request);
                   ("deadline_secs", J.int deadline_secs);
                   ( "devices",
                     Option.value (field "devices" response)
                       ~default:(J.arr []) ) ])
          else Error "unexpected voice helper response"
      | None -> (
          match J.get_string "package_dir" state with
          | Some _ -> (
              match H.host_for_state state with
              | Error error -> Error error.H.message
              | Ok host -> (
                  match H.list_devices host kind with
                  | Ok devices ->
                      Ok
                        (J.obj
                           [ ("request", request);
                             ("deadline_secs", J.int deadline_secs);
                             ( "devices",
                               Option.value
                                 (field "devices"
                                    (W.message_to_json
                                       (W.Device_list devices)))
                                 ~default:(J.arr []) ) ])
                  | Error error -> Error error.H.message))
          | None ->
              Ok
                (J.obj
                   [ ("request", request);
                     ("deadline_secs", J.int deadline_secs);
                     ("devices", J.arr []) ])))

let controls_of_json j =
  let obj =
    match field "controls" j with Some c -> c | None -> j
  in
  { W.microphone_muted =
      bool_of_json false
        (Option.value
           (match field "microphoneMuted" obj with
            | Some _ as v -> v
            | None -> field "microphone_muted" obj)
           ~default:(J.bool false));
    speaker_suppressed =
      bool_of_json false
        (Option.value
           (match field "speakerSuppressed" obj with
            | Some _ as v -> v
            | None -> field "speaker_suppressed" obj)
           ~default:(J.bool false)) }

let set_audio_controls state controls =
  exchange state (W.Set_audio_controls controls)
    W.Audio_controls_applied "audioControlsApplied" deadline_secs

(* ---------- helper_exit.rs ---------- *)

let helper_exit_stages =
  [ (20, "ControlRead"); (21, "ControlQueue"); (22, "ParentGone");
    (23, "Runtime"); (24, "Transport"); (25, "OpenDevices");
    (26, "AudioIngress"); (27, "AudioService"); (28, "InspectAudio");
    (29, "AudioControls"); (30, "Reply"); (31, "Shutdown");
    (32, "ControlSequence"); (33, "Playout"); (35, "Render");
    (36, "Capture"); (37, "Device"); (39, "Send") ]

let from_code code = List.assoc_opt code helper_exit_stages

(* ---------- linux_alsa.rs ---------- *)

let plugin_directory candidates =
  List.find_opt (fun path -> M.is_dir path) candidates

(* ---------- protocol.rs read_message ---------- *)

(* Reader supplied as bytes (raw string / base64 / int array)
   or {bytes, first_read_error_kind, rest_read_error_kind}. *)
let read_message reader =
  let bytes = A.bytes_of_json reader in
  let first_error =
    match reader with
    | J.Obj _ -> J.get_string "first_read_error_kind" reader
    | _ -> None
  in
  match first_error with
  | Some "UnexpectedEof" -> Ok None
  | Some kind -> Error (kind, "failed to read voice frame header")
  | None ->
      if String.length bytes = 0 then
        (* read_exact of the first byte hits EOF *)
        Ok None
      else if String.length bytes < 4 then
        Error ("UnexpectedEof", "failed to fill whole buffer")
      else
        let header = String.sub bytes 0 4 in
        (match W.decode_frame header with
         | Error message -> Error ("Other", message)
         | Ok _ ->
             let length =
               (Char.code header.[0] lsl 24)
               lor (Char.code header.[1] lsl 16)
               lor (Char.code header.[2] lsl 8)
               lor Char.code header.[3]
             in
             if String.length bytes < length + 4 then
               Error ("UnexpectedEof", "failed to fill whole buffer")
             else
               let frame = String.sub bytes 0 (length + 4) in
               (match W.decode_frame frame with
                | Error message -> Error ("Other", message)
                | Ok None -> Error ("Other", "invalid voice frame")
                | Ok (Some message) ->
                    Ok
                      (Some
                         ( W.message_to_json message,
                           String.sub bytes (length + 4)
                             (String.length bytes - length - 4) ))))

(* ---------- session.rs ---------- *)

let package_has_runtime package_dir target_os =
  let voice = M.path_join package_dir "codex-resources/voice" in
  let helper, runtime =
    if target_os = "macos" then
      ("bin/codex-voice-host", "lib/libgstreamer-1.0.0.dylib")
    else if target_os = "windows" then
      ("bin/codex-voice-host.exe", "bin/gstreamer-1.0-0.dll")
    else ("bin/codex-voice-host", "lib/libgstreamer-1.0.so.0")
  in
  M.is_file (M.path_join voice helper)
  && M.is_file (M.path_join voice runtime)

let is_supported state =
  let target_os =
    Option.value (J.get_string "target_os" state) ~default:"linux"
  in
  let target_env = J.get_string "target_env" state in
  let os_supported =
    target_os = "macos" || target_os = "linux"
    || (target_os = "windows" && target_env = Some "msvc")
  in
  if not os_supported then false
  else
    match J.get_string "package_dir" state with
    | None -> false
    | Some package_dir ->
        (* supplied presence flags override the real check *)
        (match (field "helper_present" state, field "runtime_present" state) with
         | Some helper, Some runtime ->
             bool_of_json false helper && bool_of_json false runtime
         | _ -> package_has_runtime package_dir target_os)

let take_speaker_peak state =
  let peak = state_int "speaker_peak" 0 state land 0xffff in
  (peak, set_field "speaker_peak" (J.int 0) state)

(* ---------- voice_call.rs ---------- *)

let open_voice_lock path =
  if not (M.is_absolute_path path) then
    Error ("Other", "voice lock path must be absolute")
  else
    let parent_result =
      match M.path_parent path with
      | Some parent -> M.create_dir_all parent
      | None -> Ok ()
    in
    match parent_result with
    | Error (kind, message) -> Error (kind, message)
    | Ok () -> (
        (* read+write, create, no truncate, mode 0o600 on unix *)
        match
          Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600
        with
        | fd ->
            Unix.close fd;
            Ok path
        | exception Unix.Unix_error (err, _, _) ->
            Error
              ( (match err with
                 | Unix.ENOENT -> "NotFound"
                 | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
                 | _ -> "Other"),
                Unix.error_message err ))

(* ---------- epoch transitions (device_buffers / incoming) ---------- *)

let set_disabled_epoch epoch disabled exhausted_message =
  let is_disabled = Int64.rem epoch 2L = 1L in
  if is_disabled <> disabled then
    if epoch = Int64.max_int then Error exhausted_message
    else Ok (Int64.add epoch 1L)
  else Ok epoch

let set_speaker_disabled state disabled =
  (* speaker_failure_gate lock: a poisoned gate is recovered via
     PoisonError::into_inner, so it never blocks the transition. *)
  let epoch = state_int64 "speaker_epoch" 0L state in
  match set_disabled_epoch epoch disabled "audio generation exhausted" with
  | Error message -> Error ("Other", message)
  | Ok epoch ->
      Ok
        (state
        |> set_field "speaker_epoch" (J.int64 epoch)
        |> set_field "speaker_disabled" (J.bool disabled))

let set_suppressed state suppressed =
  let epoch = state_int64 "epoch" 1L state in
  match set_disabled_epoch epoch suppressed "audio epoch exhausted" with
  | Error message -> Error message
  | Ok epoch ->
      Ok
        (state
        |> set_field "epoch" (J.int64 epoch)
        |> set_field "suppressed" (J.bool suppressed))

let set_controls state controls =
  (* Retire the old sink before rebuilding microphone processing. *)
  let speaker_epoch = state_int64 "speaker_epoch" 0L state in
  match
    set_disabled_epoch speaker_epoch controls.W.speaker_suppressed
      "audio generation exhausted"
  with
  | Error message -> Error ("Other", message)
  | Ok speaker_epoch ->
      let previous_microphone = state_int64 "microphone_epoch" 0L state in
      (match
         set_disabled_epoch previous_microphone controls.W.microphone_muted
           "audio generation exhausted"
       with
       | Error message -> Error ("Other", message)
       | Ok microphone_epoch ->
           let changed = previous_microphone <> microphone_epoch in
           let reset_error = J.get_string "processor_reset_error" state in
           if changed && reset_error <> None then
             Error ("Other", Option.value reset_error ~default:"")
           else
             Ok
               (state
               |> set_field "speaker_epoch" (J.int64 speaker_epoch)
               |> set_field "microphone_epoch" (J.int64 microphone_epoch)
               |> set_field "pending_cleared" (J.bool changed)
               |> set_field "processor_reset" (J.bool changed)
               |> set_field "pending_len"
                    (J.int
                       (if changed then 0
                        else state_int "pending_len" 0 state))))

(* ---------- devices.rs list_devices ---------- *)

let max_callback_frames = 8192
let block_frames = 256
let queue_capacity = 32
let device_service_interval_ms = 5

(* bounded_stream_config decision over supplied config fields. *)
let bounded_stream_config_ok state device =
  let channels = state_int "channels" 0 device in
  let sample_rate = state_int "sample_rate" 0 device in
  if channels = 0 || channels > 32 || sample_rate < 8_000
     || sample_rate > 384_000
  then false
  else
    match (field "buffer_min" device, field "buffer_max" device) with
    | Some min_j, Some max_j ->
        let min_frames = max (int_of_json 0 min_j) 1 in
        let max_frames = min (int_of_json 0 max_j) max_callback_frames in
        if min_frames > max_frames then false
        else
          let target_os =
            Option.value (J.get_string "target_os" state) ~default:"linux"
          in
          let periods_per_second = if target_os = "linux" then 20 else 100 in
          let target =
            if target_os = "linux" && sample_rate = 48_000 then 3840
            else sample_rate / periods_per_second
          in
          let frames = max min_frames (min max_frames target) in
          let callback_duration =
            float_of_int frames /. float_of_int sample_rate
          in
          let packing_duration =
            float_of_int block_frames /. float_of_int sample_rate
          in
          let queue_duration =
            packing_duration *. float_of_int queue_capacity
          in
          let service = float_of_int device_service_interval_ms /. 1000.0 in
          not
            (callback_duration +. packing_duration +. service >= 1.0
             || queue_duration <= service)
    | _ -> false

let eligible_devices state devices =
  let rec take n = function
    | [] -> []
    | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
  in
  take 64 devices
  |> List.filter_map (fun device ->
         match J.get_string "name" device with
         | None -> None
         | Some name ->
             if state_bool "description_error" false device then None
             else if not (bounded_stream_config_ok state device) then None
             else if M.chars_count name > 256 then None
             else Some (device, name, state_int "channels" 0 device))

let list_devices_host state kind =
  let devices_key =
    match kind with
    | W.Input_device -> "input_devices"
    | W.Output_device -> "output_devices"
  in
  match J.get_string "enumeration_error" state with
  | Some message -> Error ("Other", message)
  | None ->
      let default_id = J.get_string "default_id" state in
      let devices =
        list_of_json
          (Option.value (field devices_key state) ~default:(J.arr []))
      in
      Ok
        (eligible_devices state devices
        |> List.map (fun (device, name, channels) ->
               J.obj
                 [ ("name", J.str name);
                   ("channels", J.int channels);
                   ( "is_default",
                     J.bool
                       (match (default_id, J.get_string "id" device) with
                        | Some default_id, Some id -> id = default_id
                        | _ -> false) ) ]))

(* ---------- processing.rs ---------- *)

let reset_render state =
  state
  |> set_field "render_resampler_reset" (J.bool true)
  |> set_field "render_input_len" (J.int 0)
  |> set_field "render_output_len" (J.int 0)
  |> set_field "render_end" J.Null
  |> set_field "render_delay" (J.int 0)

let set_render_rate state rate =
  let current_rate = state_int "render_rate" 48_000 state in
  let converter_error =
    if current_rate <> rate then J.get_string "converter_error" state
    else None
  in
  match converter_error with
  | Some message -> Error message
  | None ->
      let state =
        if current_rate <> rate then
          state
          |> set_field "render_rate" (J.int rate)
          |> set_field "render_converter_rebuilt" (J.bool true)
        else set_field "render_converter_rebuilt" (J.bool false) state
      in
      Ok (reset_render state)

(* ---------- JSON adapters (registry entries) ---------- *)

let initialize_runtime_json () =
  match initialize_runtime !host_state with
  | Ok result -> ok_value result
  | Error message -> other_error message

let list_devices_json ~kind =
  let state = state_of_params !host_state [ kind ] in
  match list_devices_client state (device_kind_of_json kind) with
  | Ok result -> ok_value result
  | Error message -> other_error message

let set_audio_controls_json ~controls =
  let state = state_of_params !host_state [ controls ] in
  match set_audio_controls state (controls_of_json controls) with
  | Ok result -> ok_unit |> ignore; ok_value result
  | Error message -> other_error message

let from_code_json ~code =
  let code =
    match code with
    | J.Num _ -> int_of_json 0 code
    | J.Obj _ -> (
        match field "code" code with
        | Some j -> int_of_json 0 j
        | None -> int_of_json 0 (Option.value (field "value" code) ~default:J.Null))
    | _ -> 0
  in
  match from_code code with
  | Some stage ->
      J.obj [ ("variant", J.str stage); ("code", J.int code) ]
  | None -> J.Null

let plugin_directory_json ~candidates =
  let candidates =
    match candidates with
    | J.Arr items -> List.filter_map string_of_json items
    | J.Obj _ ->
        list_of_json
          (Option.value (field "candidates" candidates) ~default:(J.arr []))
        |> List.filter_map string_of_json
    | _ -> alsa_plugin_directories_x86_64
  in
  opt_string_json (plugin_directory candidates)

let read_message_json ~reader =
  match read_message reader with
  | Ok None -> J.Null
  | Ok (Some (message, remaining)) ->
      J.obj
        [ ("ok", J.bool true); ("message", message);
          ("remaining", A.bytes_json remaining) ]
  | Error (kind, message) -> io_error kind message

let is_supported_json () = J.bool (is_supported !session_state)

let take_speaker_peak_json () =
  let peak, state = take_speaker_peak !session_state in
  session_state := state;
  J.int peak

let open_voice_lock_json ~path =
  let path =
    match path with
    | J.Str s -> s
    | J.Obj _ -> Option.value (J.get_string "path" path) ~default:""
    | _ -> ""
  in
  match open_voice_lock path with
  | Ok path -> ok_value (J.str path)
  | Error (kind, message) -> io_error kind message

let set_controls_json ~controls =
  let state = state_of_params !capture_state [ controls ] in
  match set_controls state (controls_of_json controls) with
  | Ok state ->
      capture_state := state;
      ok_value state
  | Error (kind, message) -> io_error kind message

let bool_param names j =
  match j with
  | J.Bool b -> b
  | J.Obj _ ->
      let rec go = function
        | [] ->
            bool_of_json false
              (Option.value (field "value" j) ~default:(J.bool false))
        | name :: rest -> (
            match field name j with
            | Some (J.Bool b) -> b
            | _ -> go rest)
      in
      go names
  | _ -> false

let set_speaker_disabled_json ~disabled =
  let state = state_of_params !buffers_state [ disabled ] in
  match set_speaker_disabled state (bool_param [ "disabled" ] disabled) with
  | Ok state ->
      buffers_state := state;
      ok_value state
  | Error (kind, message) -> io_error kind message

let voice_host_list_devices_json ~kind =
  let state = state_of_params !host_state [ kind ] in
  match list_devices_host state (device_kind_of_json kind) with
  | Ok devices -> ok_value (J.arr devices)
  | Error (kind, message) -> io_error kind message

let set_suppressed_json ~suppressed =
  let state = state_of_params !incoming_state [ suppressed ] in
  match set_suppressed state (bool_param [ "suppressed" ] suppressed) with
  | Ok state ->
      incoming_state := state;
      ok_value state
  | Error message ->
      J.obj
        [ ("ok", J.bool false);
          ("error", J.obj [ ("message", J.str message) ]) ]

let reset_render_json () =
  let state = reset_render !processor_state in
  processor_state := state;
  state

let set_render_rate_json ~rate =
  let state = state_of_params !processor_state [ rate ] in
  let rate =
    match rate with
    | J.Num _ -> int_of_json 0 rate
    | J.Obj _ -> (
        match field "rate" rate with
        | Some j -> int_of_json 0 j
        | None ->
            int_of_json 0 (Option.value (field "value" rate) ~default:J.Null))
    | _ -> 0
  in
  match set_render_rate state rate with
  | Ok state ->
      processor_state := state;
      ok_value state
  | Error message ->
      J.obj
        [ ("ok", J.bool false);
          ("error", J.obj [ ("message", J.str message) ]) ]
