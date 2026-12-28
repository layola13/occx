(* Provider voice host install context semantics.
   Scope: voice-host pure decision/state bodies (device
   buffers, incoming RTP ingress, playback writer, processing
   deadlines, audio track pacing, playout pipeline shape,
   transport bounds, service failures, helper main verdicts)
   and install-context crate bodies. Native audio/GStreamer/
   WebRTC execution stays in the helper engine; every bound,
   epoch rule, wording and ordering is transcribed 1:1.
   Reuse: Codex_json/Codex_encoding_utilities executed; local_providers ollama semver
   is the package-manifest version parser. No network/login/
   dialogue verification. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Local_providers = Codex_local_providers_websocket

(* ================================================================== *)
(* 1. service_failure.rs + devices_unavailable.rs                     *)
(* ================================================================== *)
type vh_service_failure =
  | Vh_playout
  | Vh_render
  | Vh_capture
  | Vh_device
  | Vh_send
let vh_service_failure_display = function
  | Vh_playout -> "audio playout failed"
  | Vh_render -> "audio rendering failed"
  | Vh_capture -> "audio capture processing failed"
  | Vh_device -> "audio device failed"
  | Vh_send -> "voice audio send failed"
let vh_devices_unavailable_error =
  "audio devices unavailable for this helper target"

(* ================================================================== *)
(* 2. device_buffers.rs: blocks, epochs, packer, boundary, playback   *)
(* ================================================================== *)
let vh_block = 256
let vh_queue_capacity = 32
let vh_max_callback_frames = vh_block * vh_queue_capacity
let vh_capture_gap_tolerance_ms = 20
let vh_linux_48k_period = 3840
let vh_max_capture_age_secs = 1
let vh_device_service_interval_ms = 5
let vh_max_processing_delay_ms = 500
let vh_send_timeout_ms = 100
(* Epochs start at 1; odd = disabled/suppressed, even =
   active. set_disabled only advances on an actual parity
   change; overflow is the verbatim exhaustion error. *)
let vh_epoch_disabled epoch = epoch mod 2 = 1
let vh_set_disabled epoch disabled =
  if vh_epoch_disabled epoch <> disabled then
    if epoch = max_int then Error "audio generation exhausted"
    else Ok (epoch + 1)
  else Ok epoch
let vh_set_suppressed epoch suppressed =
  if vh_epoch_disabled epoch <> suppressed then
    if epoch = max_int then Error "audio epoch exhausted"
    else Ok (epoch + 1)
  else Ok epoch
(* Buffers::new capacity: budget = 500ms processing + 100ms
   send + 2*5ms service; samples = ceil(rate*budget_ns/1e9);
   slots = ceil((samples + MAX_CALLBACK_FRAMES + BLOCK)/BLOCK).
   Playback queue is the fixed 32. *)
let vh_buffer_budget_ns =
  (vh_max_processing_delay_ms + vh_send_timeout_ms
  + (2 * vh_device_service_interval_ms))
  * 1_000_000
let vh_buffer_capacity rate =
  let samples =
    (rate * vh_buffer_budget_ns + 999_999_999) / 1_000_000_000
  in
  (samples + vh_max_callback_frames + vh_block + vh_block - 1)
  / vh_block
(* take_state: failure surfaces before peaks; peaks swap to
   zero on read (meter reads clear accumulated peaks). *)
let vh_take_state ~failed ~microphone_peak ~speaker_peak =
  if failed then Error "audio device failed"
  else Ok (microphone_peak, speaker_peak, 0, 0)
(* FramePacker::push full-block rejection: dropping is only
   allowed for suppressed (odd) generations or all-silence
   blocks; an active generation with real audio fails. *)
let vh_packer_rejection_verdict ~generation ~any_nonzero =
  if generation mod 2 = 0 || any_nonzero then `Fail else `Drop
(* discard_capture_gap: partial block whose end is more than
   20ms before the new start is discarded. Times in ms. *)
let vh_capture_gap_discards ~partial_start_ms ~partial_len ~rate
    ~start_ms =
  let end_ms =
    partial_start_ms
    +. (float_of_int partial_len /. rate *. 1000.0)
  in
  start_ms -. end_ms > float_of_int vh_capture_gap_tolerance_ms
(* CaptureBoundary::accepts: odd generation or generation
   change resets and rejects the current callback; then
   capture must be >= cutoff (first callback time) and
   non-decreasing vs previous accepted capture. *)
type vh_capture_boundary = {
  mutable vh_cb_generation : int option;
  mutable vh_cb_cutoff : float option;
  mutable vh_cb_previous : float option;
}
let vh_capture_boundary_create () =
  { vh_cb_generation = None; vh_cb_cutoff = None;
    vh_cb_previous = None }
let vh_capture_boundary_accepts boundary ~generation ~callback
    ~capture =
  if generation mod 2 = 1 || boundary.vh_cb_generation <> Some generation
  then begin
    boundary.vh_cb_generation <- Some generation;
    boundary.vh_cb_cutoff <- None;
    boundary.vh_cb_previous <- None;
    false
  end
  else begin
    let cutoff =
      match boundary.vh_cb_cutoff with
      | Some c -> c
      | None ->
          boundary.vh_cb_cutoff <- Some callback;
          callback
    in
    let accepted =
      capture >= cutoff
      &&
      match boundary.vh_cb_previous with
      | None -> true
      | Some previous -> capture >= previous
    in
    if accepted then boundary.vh_cb_previous <- Some capture;
    accepted
  end
(* Playback::next admission: even epoch, frame generation =
   epoch, 0 < len <= BLOCK; stale scan bounded by queue
   capacity; emitted sample is 0.0 when epoch odd or sample
   non-finite, else clamped to [-1, 1]. *)
let vh_playback_frame_admitted ~epoch ~generation ~len =
  epoch mod 2 = 0 && generation = epoch && len > 0 && len <= vh_block
let vh_playback_sample ~epoch sample =
  if epoch mod 2 = 1 || not (Float.is_finite sample) then 0.0
  else max (-1.0) (min 1.0 sample)
(* push_playback queued accounting: add before push, subtract
   back on rejection. *)
let vh_push_playback_accounting ~queued ~len ~push_ok =
  if push_ok then Ok (queued + len) else Error queued

(* ================================================================== *)
(* 3. incoming.rs: RTP ingress permits and staleness                  *)
(* ================================================================== *)
let vh_incoming_packets = 64
let vh_incoming_bytes = 2 * 1024 * 1024
let vh_incoming_packet_bytes = 64 * 1024
let vh_opus_payload_type = 111
let vh_incoming_stale_secs = 1
type vh_ingress_verdict =
  | Vh_ingress_drop_silently
  | Vh_ingress_fail
  | Vh_ingress_accept
(* receive() order: suppressed/failed drops silently; size,
   payload type or SSRC change fails the stream (and binds
   SSRC only after those checks pass); stale (>1s) drops;
   permit exhaustion drops; marshal mismatch fails. *)
let vh_ingress_verdict ~epoch ~failed ~size ~payload_type ~ssrc
    ~bound_ssrc ~age_secs ~packet_permit ~bytes_permit
    ~marshal_ok =
  if epoch mod 2 = 1 || failed then Vh_ingress_drop_silently
  else if
    size > vh_incoming_packet_bytes
    || payload_type <> vh_opus_payload_type
    ||
    (match bound_ssrc with
     | Some bound -> bound <> ssrc
     | None -> false)
  then Vh_ingress_fail
  else if age_secs > float_of_int vh_incoming_stale_secs then
    Vh_ingress_drop_silently
  else if not packet_permit || not bytes_permit then
    Vh_ingress_drop_silently
  else if not marshal_ok then Vh_ingress_fail
  else Vh_ingress_accept
(* take(): failed is an error; scans at most PACKETS queued,
   skipping wrong-epoch and stale (>1s) packets. *)
let vh_incoming_take_verdict ~failed ~epoch ~packet_epoch ~age_secs =
  if failed then Error "incoming audio failed"
  else if
    epoch mod 2 = 0 && packet_epoch = epoch
    && age_secs <= float_of_int vh_incoming_stale_secs
  then Ok `Deliver
  else Ok `Skip

(* ================================================================== *)
(* 4. playback.rs writer budget + audio_sink caps                     *)
(* ================================================================== *)
let vh_linux_48k_limit =
  (2 * vh_linux_48k_period) + vh_block - 1
(* write(): empty or non-multiple-of-4 is invalid buffer;
   only the first BLOCK samples are framed; non-finite is
   invalid sample; producer lock poison is writer failed.
   Budget: linux 48k uses LINUX_48K_LIMIT with wait
   2*period/48 ms; otherwise rate/windows (linux 10, else
   25) with 100ms wait. Limit also caps at BLOCK*capacity.
   Deadline expiry drops the chunk but reports it consumed. *)
let vh_playback_write_shape byte_len =
  if byte_len = 0 || byte_len mod 4 <> 0 then
    Error "invalid speaker buffer"
  else Ok (min (byte_len / 4) vh_block)
let vh_playback_budget ~is_linux ~rate =
  if is_linux && rate = 48_000 then
    (vh_linux_48k_limit, 2 * vh_linux_48k_period / 48)
  else
    let windows_per_second = if is_linux then 10 else 25 in
    (rate / windows_per_second, 100)
let vh_playback_limit ~budget ~queue_capacity =
  min budget (vh_block * queue_capacity)
type vh_playback_write_outcome =
  | Vh_write_cancelled
  | Vh_write_queued
  | Vh_write_dropped_consumed
  | Vh_write_wait
let vh_playback_write_step ~epoch ~current_epoch ~failed ~queued
    ~frame_len ~limit ~queue_full ~past_deadline =
  if epoch mod 2 = 1 || current_epoch <> epoch || failed then
    Vh_write_cancelled
  else if queued + frame_len <= limit && not queue_full then
    Vh_write_queued
  else if past_deadline then Vh_write_dropped_consumed
  else Vh_write_wait
let vh_playback_write_errors =
  [ "invalid speaker buffer"; "invalid speaker sample";
    "speaker writer failed"; "speaker writer cancelled";
    "speaker queue failed" ]
(* audio_sink: element name, caps and flow errors. *)
let vh_sink_element_name = "CodexPrivateAudioSink"
let vh_sink_unbound_error = "speaker not bound"
let vh_sink_invalid_caps_error = "invalid speaker caps"

(* ================================================================== *)
(* 5. processing.rs deadlines and encode shape                        *)
(* ================================================================== *)
let vh_processing_block = 480
let vh_processing_late = "voice processing fell behind"
let vh_opus_frame_samples = 960
let vh_opus_max_packet_bytes = 1275
let vh_pending_capacity = 960
(* Converter backlog: frame longer than its sample array,
   input queue over one second of rate, or output over
   48_000 all reject with the same wording. *)
let vh_converter_backlog_verdict ~frame_len ~input_len ~rate
    ~output_len =
  if
    frame_len > vh_block || input_len + frame_len > rate
    || output_len > 48_000
  then Error "voice resampler backlog exceeded"
  else Ok ()
(* validate_callback_timing: service interval + per-direction
   (frames+BLOCK)/rate + (output_delay+BLOCK)/48000 must be
   strictly below 500ms. *)
let vh_callback_timing_verdict ~input_frames ~output_frames
    ~input_rate ~output_rate ~input_delay ~output_delay =
  let direction frames rate delay =
    (float_of_int (frames + vh_block) /. float_of_int rate)
    +. (float_of_int (delay + vh_processing_block) /. 48_000.0)
  in
  let total_secs =
    (float_of_int vh_device_service_interval_ms /. 1000.0)
    +. direction input_frames input_rate input_delay
    +. direction output_frames output_rate output_delay
  in
  if total_secs >= float_of_int vh_max_processing_delay_ms /. 1000.0
  then Error "audio callback timing exceeds processing deadline"
  else Ok ()
(* capture(): pre-cutoff frames vanish; gap over tolerance
   resets history but keeps cutoff; age over 500ms or
   age+render_delay (floored at 0) over 500ms is PROCESSING_LATE;
   non-finite APM output rejects; encode at exactly 960. *)
let vh_capture_delay_verdict ~capture_age_ms ~render_delay_ms =
  if capture_age_ms > vh_max_processing_delay_ms then
    Error vh_processing_late
  else
    let delay = max 0 (capture_age_ms + render_delay_ms) in
    if delay > vh_max_processing_delay_ms then
      Error vh_processing_late
    else Ok delay
let vh_processing_errors =
  [ "failed to create voice resampler";
    "voice resampler backlog exceeded";
    "invalid voice resampler input";
    "invalid voice resampler output";
    "failed to resample voice audio";
    "failed to create voice encoder";
    "audio callback timing exceeds processing deadline";
    "voice echo reference failed"; "invalid voice echo delay";
    "voice capture processing failed";
    "invalid processed voice audio"; "failed to encode voice audio";
    vh_processing_late ]
(* APM config shape: echo canceller + noise suppression +
   gain controller 2 adaptive digital, 48k mono both ways;
   encoder 48k mono VoIP. *)
let vh_apm_shape =
  [ ("echo_canceller", "default"); ("noise_suppression", "default");
    ("gain_controller2.adaptive_digital", "default");
    ("capture_config", "48000/1"); ("render_config", "48000/1");
    ("encoder", "48000/mono/voip") ]

(* ================================================================== *)
(* 6. audio_track.rs pacing + playout.rs pipeline shape               *)
(* ================================================================== *)
let vh_track_codec =
  [ ("mime_type", "audio/opus"); ("clock_rate", "48000");
    ("channels", "2"); ("sdp_fmtp_line", "minptime=10;useinbandfec=1");
    ("payload_type", string_of_int vh_opus_payload_type);
    ("stream_id", "realtime"); ("track_label", "microphone") ]
let vh_track_id_of_ssrc ssrc = Printf.sprintf "audio-%d" ssrc
(* send(): elapsed floors to whole 20ms packets; gap writes
   chunk at 3600s with +1ns bias; end advances by
   skipped+20ms from previous end or frame time; whole send
   bounded by 100ms timeout. *)
let vh_track_skipped_ms elapsed_ms = elapsed_ms / 20 * 20
let vh_track_gap_chunks skipped_ms =
  let rec go remaining acc =
    if remaining <= 0 then List.rev acc
    else
      let chunk = min remaining 3_600_000 in
      go (remaining - chunk) (chunk :: acc)
  in
  go skipped_ms []
let vh_track_end_ms ~previous_end_ms ~frame_at_ms ~skipped_ms =
  (match previous_end_ms with
   | Some e -> e
   | None -> frame_at_ms)
  + skipped_ms + 20
(* send_muted_silence: no-op before current end; silence
   packet encoded once from 960 zero samples and reused. *)
let vh_muted_silence_due ~end_ms ~at_ms =
  match end_ms with None -> true | Some e -> at_ms >= e
let vh_track_errors =
  [ "failed to register voice codec"; "failed to create voice track";
    "failed to create voice silence encoder";
    "failed to encode voice silence"; "voice silence unavailable";
    "failed to advance voice clock"; "failed to send voice audio";
    "voice audio sender stalled" ]
(* playout pipeline: explicit element chain, jitter 60ms
   slave, drop-on-latency false, do-lost true, no
   retransmission; opusdec plc true, inband-fec false;
   appsrc live, time format, non-blocking, 64 buffers /
   2MiB; bus Error/Eos/ClockLost fail, Latency recalculates,
   all messages dropped. *)
let vh_playout_elements =
  [ "appsrc"; "rtpjitterbuffer"; "rtpopusdepay"; "opusdec";
    "audioconvert"; "audioresample"; "capsfilter";
    vh_sink_element_name ]
let vh_playout_jitter =
  [ ("latency", "60"); ("mode", "slave");
    ("drop-on-latency", "false"); ("do-lost", "true");
    ("do-retransmission", "false") ]
let vh_playout_appsrc =
  [ ("is_live", "true"); ("format", "time"); ("block", "false");
    ("max_buffers", "64"); ("max_bytes", "2097152") ]
type vh_bus_message =
  | Vh_bus_error
  | Vh_bus_eos
  | Vh_bus_clock_lost
  | Vh_bus_latency
  | Vh_bus_other
let vh_bus_message_effect = function
  | Vh_bus_error | Vh_bus_eos | Vh_bus_clock_lost -> `Fail
  | Vh_bus_latency -> `Recalculate_latency
  | Vh_bus_other -> `Ignore
(* push(): packet before anchor is silently dropped;
   timestamp overflow and shared buffer are errors. *)
let vh_playout_push_verdict ~before_anchor ~overflow ~shared
    ~rejected =
  if before_anchor then Ok `Dropped
  else if overflow then Error "audio timestamp overflow"
  else if shared then Error "audio packet unexpectedly shared"
  else if rejected then Error "audio pipeline rejected packet"
  else Ok `Pushed
let vh_playout_errors =
  [ "audio runtime initialization failed"; "jitter buffer unavailable";
    "audio depayloader unavailable"; "audio decoder unavailable";
    "audio converter unavailable"; "audio resampler unavailable";
    "audio format filter unavailable";
    "audio pipeline assembly failed"; "audio pipeline linking failed";
    "audio bus unavailable"; "audio pipeline start failed";
    "audio clock unavailable"; "audio timestamp overflow";
    "audio packet unexpectedly shared";
    "audio pipeline rejected packet"; "audio playback failed";
    "audio latency negotiation failed" ]

(* ================================================================== *)
(* 7. transport.rs / transport_runtime.rs / main.rs verdicts          *)
(* ================================================================== *)
let vh_transport_wait_secs = 15
let vh_max_remote_channels = 32
let vh_max_remote_candidates = 32
let vh_max_inbound_streams = 32
let vh_helper_protocol = 1
let vh_parent_gone_sleep_secs = 2
let vh_control_channel_bound = 1
(* main() argv: exactly --build-commit prints commit (or
   "dev"); no args runs; anything else exits 2. *)
type vh_main_argv =
  | Vh_argv_build_commit
  | Vh_argv_run
  | Vh_argv_exit_2
let vh_main_argv_verdict args =
  match args with
  | [ "--build-commit" ] -> Vh_argv_build_commit
  | [] -> Vh_argv_run
  | _ -> Vh_argv_exit_2
let vh_build_commit = function Some c -> c | None -> "dev"
(* Hello must match protocol 1 + this build commit exactly;
   EOF before hello is a clean Ok exit. *)
let vh_hello_verdict ~protocol ~build_commit ~expected_commit =
  if protocol = vh_helper_protocol && build_commit = expected_commit
  then Ok ()
  else Error "incompatible voice helper"
(* input_channel: unset mixes all channels; explicit 1-based
   selection sorts/dedups, never falls back; empty or
   out-of-range rejects. Sample is the mean of selected. *)
let vh_input_channel_indices selected channels =
  let indices =
    match selected with
    | None -> List.init channels (fun i -> i)
    | Some picks -> List.map (fun c -> c - 1) picks
  in
  if
    indices = []
    || List.exists (fun i -> i < 0 || i >= channels) indices
  then Error "selected microphone channels unavailable"
  else
    let sorted = List.sort compare indices in
    let rec dedup = function
      | a :: (b :: _ as rest) when a = b -> dedup rest
      | a :: rest -> a :: dedup rest
      | [] -> []
    in
    Ok (dedup sorted)
let vh_input_channel_sample indices frame =
  let sum =
    List.fold_left (fun acc i -> acc +. frame.(i)) 0.0 indices
  in
  sum /. float_of_int (List.length indices)
(* devices.rs wordings and bounds (native execution in the
   helper; eligibility/selection verdicts transcribed). *)
let vh_device_errors =
  [ "audio device failed"; "audio generation exhausted";
    "selected audio device unavailable";
    "microphone configuration unavailable";
    "speaker configuration unavailable";
    "audio callback size unavailable"; "failed to open microphone";
    "microphone period unavailable"; "unsupported microphone period";
    "failed to open speaker"; "failed to start speaker";
    "failed to start microphone"; "speaker writer failed";
    "unsupported audio device configuration";
    "audio callback size range unavailable";
    "unsupported audio callback size range";
    "unsupported audio callback timing" ]
(* Stream error handling: Xrun is tolerated, every other
   kind marks the buffers failed. *)
let vh_stream_error_effect kind =
  if kind = "Xrun" then `Tolerate else `Fail_buffers
(* Peak recording: atomic max of |sample| scaled to u16. *)
let vh_peak_update current sample =
  let scaled =
    int_of_float (min 1.0 (Float.abs sample) *. 65535.0)
  in
  max current scaled

(* ================================================================== *)
(* 8. install-context: layout, method, bundled resources              *)
(* ================================================================== *)
let ic_bin_dirname = "bin"
let ic_package_metadata_filename = "codex-package.json"
let ic_path_dirname = "codex-path"
let ic_releases_dirname = "releases"
let ic_resources_dirname = "codex-resources"
let ic_standalone_packages_dirname = "standalone"
let ic_code_mode_host_name windows =
  if windows then "codex-code-mode-host.exe"
  else "codex-code-mode-host"
let ic_default_rg_command windows = if windows then "rg.exe" else "rg"
type ic_install_method =
  | Ic_standalone of string * string option * [ `Unix | `Windows ]
  | Ic_npm
  | Ic_bun
  | Ic_pnpm
  | Ic_vite_plus
  | Ic_brew
  | Ic_other
(* Env override precedence in current(): vite-plus, pnpm,
   npm, bun (presence only, value ignored). *)
let ic_method_override ~vite_plus ~pnpm ~npm ~bun =
  if vite_plus then Some Ic_vite_plus
  else if pnpm then Some Ic_pnpm
  else if npm then Some Ic_npm
  else if bun then Some Ic_bun
  else None
let ic_override_env_names =
  [ "CODEX_MANAGED_BY_VITE_PLUS"; "CODEX_MANAGED_BY_PNPM";
    "CODEX_MANAGED_BY_NPM"; "CODEX_MANAGED_BY_BUN" ]
(* Path helpers over '/'-separated absolute paths (canonical
   form is the caller's; verdicts mirror Path semantics). *)
let ic_parent path =
  (* Path::parent: "/" has none, a bare name's parent is "",
     "/name"'s parent is "/".  Trailing separators are ignored
     by component parsing upstream. *)
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  if path = "/" || path = "" then None
  else
    match String.rindex_opt path '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)
let ic_file_name path =
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  match String.rindex_opt path '/' with
  | None -> Some path
  | Some i ->
      let name =
        String.sub path (i + 1) (String.length path - i - 1)
      in
      if name = "" then None else Some name
let ic_join dir name =
  (* Path::join: an absolute name replaces the base entirely. *)
  if name <> "" && name.[0] = '/' then name
  else if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name
let ic_starts_with ~prefix path =
  (* Path::starts_with is component-wise: "/" prefixes every
     absolute path, "/opt/homebrew" does not prefix
     "/opt/homebrew2". *)
  if prefix = "/" then path <> "" && path.[0] = '/'
  else
    U.starts_with ~prefix path
    && (String.length path = String.length prefix
       || path.[String.length prefix] = '/')
type ic_package_layout = {
  ic_package_dir : string;
  ic_bin_dir : string;
  ic_resources_dir : string option;
  ic_path_dir : string option;
}
(* from_package_bin_dir: bin dir must exist and package dir
   must contain codex-package.json; resources/path dirs are
   present only when they exist. *)
let ic_layout_from_bin_dir ~bin_dir ~is_dir ~is_file =
  if not (is_dir bin_dir) then None
  else
    match ic_parent bin_dir with
    | None -> None
    | Some package_dir ->
        if
          not
            (is_file
               (ic_join package_dir ic_package_metadata_filename))
        then None
        else
          let existing name =
            let dir = ic_join package_dir name in
            if is_dir dir then Some dir else None
          in
          Some
            { ic_package_dir = package_dir;
              ic_bin_dir = bin_dir;
              ic_resources_dir = existing ic_resources_dirname;
              ic_path_dir = existing ic_path_dirname }
(* from_exe dispatch on exe dir name: bin -> package bin;
   codex-resources -> sibling bin; MacOS -> CodexCLI.app
   bundle sibling bin (Contents check); anything else None.
   Windows root layout requires layoutVersion=1 and
   entrypoint naming this exact executable. *)
let ic_layout_from_exe ~exe_path ~is_dir ~is_file =
  match ic_parent exe_path with
  | None -> None
  | Some exe_dir -> (
      match ic_file_name exe_dir with
      | Some name when name = ic_bin_dirname ->
          ic_layout_from_bin_dir ~bin_dir:exe_dir ~is_dir ~is_file
      | Some name when name = ic_resources_dirname -> (
          match ic_parent exe_dir with
          | None -> None
          | Some package_dir ->
              ic_layout_from_bin_dir
                ~bin_dir:(ic_join package_dir ic_bin_dirname)
                ~is_dir ~is_file)
      | Some "MacOS" -> (
          match ic_parent exe_dir with
          | None -> None
          | Some contents -> (
              match ic_parent contents with
              | None -> None
              | Some bundle ->
                  if
                    ic_file_name contents <> Some "Contents"
                    || ic_file_name bundle <> Some "CodexCLI.app"
                  then None
                  else
                    match ic_parent bundle with
                    | None -> None
                    | Some outer ->
                        ic_layout_from_bin_dir
                          ~bin_dir:(ic_join outer ic_bin_dirname)
                          ~is_dir ~is_file))
      | _ -> None)
let ic_windows_root_layout_verdict ~layout_version ~entrypoint
    ~exe_file_name =
  layout_version = Some 1 && entrypoint = Some exe_file_name
(* standalone: release dir (package dir or exe parent) must
   sit under {codex_home}/packages/standalone/releases;
   resources dir present only when it exists. *)
let ic_standalone_method ~exe_path ~codex_home ~package_layout
    ~is_dir ~windows =
  match codex_home with
  | None -> None
  | Some home ->
      let release_dir =
        match package_layout with
        | Some layout -> Some layout.ic_package_dir
        | None -> ic_parent exe_path
      in
      (match release_dir with
       | None -> None
       | Some release_dir ->
           let releases_root =
             ic_join
               (ic_join
                  (ic_join home "packages")
                  ic_standalone_packages_dirname)
               ic_releases_dirname
           in
           if not (ic_starts_with ~prefix:releases_root release_dir)
           then None
           else
             let resources = ic_join release_dir ic_resources_dirname in
             Some
               (Ic_standalone
                  ( release_dir,
                    (if is_dir resources then Some resources
                     else None),
                    if windows then `Windows else `Unix )))
(* install_method_from_exe: standalone first, then macOS
   Homebrew prefixes, else Other. *)
let ic_install_method_from_exe ~exe_path ~codex_home
    ~package_layout ~is_dir ~is_macos ~windows =
  match
    ic_standalone_method ~exe_path ~codex_home ~package_layout
      ~is_dir ~windows
  with
  | Some method_ -> method_
  | None ->
      if
        is_macos
        && (ic_starts_with ~prefix:"/opt/homebrew" exe_path
           || ic_starts_with ~prefix:"/usr/local" exe_path)
      then Ic_brew
      else Ic_other
(* from_exe: override wins; no exe is Other; package layout
   is computed regardless of override. *)
let ic_from_exe_method ~exe_path ~method_override ~codex_home
    ~package_layout ~is_dir ~is_macos ~windows =
  match method_override with
  | Some method_ -> method_
  | None -> (
      match exe_path with
      | None -> Ic_other
      | Some exe_path ->
          ic_install_method_from_exe ~exe_path ~codex_home
            ~package_layout ~is_dir ~is_macos ~windows)
(* executable_stamp: (len, mtime); matches is None when
   either stamp is unavailable. *)
let ic_matches_stamp stored current =
  match (stored, current) with
  | Some a, Some b -> Some (a = b)
  | _ -> None
(* package_manifest: read {package}/codex-package.json,
   parse {version: semver}; any failure is None. Version
   parsing reuses the local_providers ollama semver body. *)
let ic_package_manifest_version ~layout ~read_file =
  match layout with
  | None -> None
  | Some layout -> (
      match
        read_file
          (ic_join layout.ic_package_dir
             ic_package_metadata_filename)
      with
      | None -> None
      | Some contents -> (
          match J.of_string contents with
          | Error _ -> None
          | Ok (J.Obj fields) -> (
              (* serde derive: unknown fields ignored, a duplicate
                 known field is an error, version must be a string
                 holding a strict semver. *)
              match
                List.filter (fun (key, _) -> key = "version") fields
              with
              | [ (_, J.Str version) ] ->
                  Local_providers.semver_parse version
              | _ -> None)
          | Ok _ -> None))
(* rg_command: package path_dir rg, then standalone
   resources rg, then bare default; bundled only if file. *)
let ic_rg_command ~layout ~method_ ~is_file ~windows =
  let default = ic_default_rg_command windows in
  let from_dir = function
    | None -> None
    | Some dir ->
        let candidate = ic_join dir default in
        if is_file candidate then Some candidate else None
  in
  match
    from_dir
      (match layout with
       | Some l -> l.ic_path_dir
       | None -> None)
  with
  | Some path -> path
  | None -> (
      match
        from_dir
          (match method_ with
           | Ic_standalone (_, resources, _) -> resources
           | _ -> None)
      with
      | Some path -> path
      | None -> default)
(* bundled_resource: package resources first, then
   standalone resources; file must exist. *)
let ic_bundled_resource ~layout ~method_ ~file_name ~is_file =
  let from_dir = function
    | None -> None
    | Some dir ->
        let candidate = ic_join dir file_name in
        if is_file candidate then Some candidate else None
  in
  match
    from_dir
      (match layout with
       | Some l -> l.ic_resources_dir
       | None -> None)
  with
  | Some path -> Some path
  | None ->
      from_dir
        (match method_ with
         | Ic_standalone (_, resources, _) -> resources
         | _ -> None)
(* code_mode_host_program: bundled resource, else beside
   bin/release/exe dir when that file exists, else exe
   parent join unconditionally, else bare name. *)
let ic_code_mode_host_program ~layout ~method_ ~exe_path ~is_file
    ~windows =
  let name = ic_code_mode_host_name windows in
  match ic_bundled_resource ~layout ~method_ ~file_name:name ~is_file with
  | Some path -> path
  | None ->
      let executable_dir =
        match layout with
        | Some l -> Some l.ic_bin_dir
        | None -> (
            match method_ with
            | Ic_standalone (release_dir, _, _) -> Some release_dir
            | _ -> (
                match exe_path with
                | Some exe -> ic_parent exe
                | None -> None))
      in
      let beside =
        match executable_dir with
        | Some dir ->
            let candidate = ic_join dir name in
            if is_file candidate then Some candidate else None
        | None -> None
      in
      (match beside with
       | Some path -> path
       | None -> (
           match exe_path with
           | Some exe -> (
               match ic_parent exe with
               | Some parent -> ic_join parent name
               | None -> name)
           | None -> name))