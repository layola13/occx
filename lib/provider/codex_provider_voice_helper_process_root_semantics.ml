(* Completeness deepening round 16 (2026-12-25): realtime-webrtc
   voice helper process root supply, semantic 1:1 at 52baeae.
   Transcribes the本体 round 14 left as supplied response state:
   realtime-webrtc/src/client.rs whole (ConnectionError,
   VoiceHost::{connect, open_devices, list_devices,
   set_audio_controls, begin_audio_controls, inspect_audio,
   start_transport, apply_answer, apply_answer_message,
   initialize_runtime, close, exchange, request, next_response},
   child_environment), over the pipe-process semantics of
   utils/pty/src/{pipe,process,process_group}.rs it rides on
   (128-deep writer channel, 8KiB stdout chunks, stderr drained
   and discarded, exit code 128+signal, SIGKILL to the child's
   process group on terminate/drop, waiter reaps).

   The helper is a real child process: package canonicalization
   and the physical-package gate, the allowlisted child
   environment chained with RUNTIME_ENVIRONMENT (plus the Linux
   ALSA_PLUGIN_DIR insert), spawn in the package root with its
   own process group, framed request/response exchanges under
   the upstream deadlines (5s, 30s runtime initialization and
   Hello, 20s transport), partial-frame retention across a
   deadline, the 250ms exit observation after stdout EOF with
   the HelperExitStage phase, and close/terminate cleanup all
   execute here.  Frame codec, message shapes and the SDP bound
   and the exit-stage table are reused from
   Codex_webrtc_signaling; the ALSA candidate list is the
   linux_alsa.rs本体 (the voice-media module keeps its own
   copy for its registry entry; overlap registered), and that
   module's supplied-response exchanges now fall back to this
   real host when the state carries a package_dir and no
   injected outcome.
   Copy complete first; literals verbatim.  SDP bodies (ICE
   credentials) and child stderr are never logged or returned
   by value across the JSON boundary: length/redacted only. *)

module J = Codex_json
module W = Codex_webrtc_signaling

let registry_count = 16
let codex_provider_voice_helper_process_root_registry_count = registry_count

let deadline_secs = 5.0
let runtime_initialization_deadline_secs = 30.0
let transport_deadline_secs = 20.0
let exit_observation_secs = 0.25
let writer_channel_capacity = 128
let stdout_chunk_bytes = 8192

(* ---------- client.rs ConnectionError ---------- *)

type connection_error =
  | Voice_in_use
  | Negotiation_timed_out
  | Failed
  | Helper_startup
  | Runtime_initialization
  | Transport
  | Audio_devices
  | Audio_controls
  | Audio_session
  | Shutdown

let connection_error_name = function
  | Voice_in_use -> "VoiceInUse"
  | Negotiation_timed_out -> "NegotiationTimedOut"
  | Failed -> "Failed"
  | Helper_startup -> "HelperStartup"
  | Runtime_initialization -> "RuntimeInitialization"
  | Transport -> "Transport"
  | Audio_devices -> "AudioDevices"
  | Audio_controls -> "AudioControls"
  | Audio_session -> "AudioSession"
  | Shutdown -> "Shutdown"

let connection_error_display = function
  | Voice_in_use ->
      "timed out waiting for voice in another terminal to stop. Try again."
  | Negotiation_timed_out -> "voice negotiation timed out"
  | Failed -> "voice connection failed"
  | Helper_startup -> "voice helper could not start"
  | Runtime_initialization -> "voice audio runtime could not initialize"
  | Transport -> "voice transport could not connect"
  | Audio_devices ->
      "voice audio devices could not open; check microphone and speaker setup"
  | Audio_controls -> "voice audio controls failed"
  | Audio_session -> "voice audio session stopped unexpectedly"
  | Shutdown -> "voice helper could not shut down cleanly"

let helper_exit_stage_name = function
  | W.Control_read -> "ControlRead"
  | W.Control_queue -> "ControlQueue"
  | W.Parent_gone -> "ParentGone"
  | W.Runtime_stage -> "Runtime"
  | W.Transport_stage -> "Transport"
  | W.Open_devices_stage -> "OpenDevices"
  | W.Audio_ingress -> "AudioIngress"
  | W.Audio_service -> "AudioService"
  | W.Inspect_audio_stage -> "InspectAudio"
  | W.Audio_controls_stage -> "AudioControls"
  | W.Reply -> "Reply"
  | W.Shutdown_stage -> "Shutdown"
  | W.Control_sequence -> "ControlSequence"
  | W.Playout -> "Playout"
  | W.Render -> "Render"
  | W.Capture -> "Capture"
  | W.Device -> "Device"
  | W.Send_stage -> "Send"

(* anyhow-shaped error: message verbatim, io kind where upstream
   carries one, the ConnectionError arm where upstream raises
   one, and the tokio Elapsed arm start_transport matches on. *)
type error = {
  message : string;
  kind : string option;
  connection : connection_error option;
  elapsed : bool;
  exit_code : int option;
  exit_phase : string option;
}

let make_error ?kind ?connection ?(elapsed = false) ?exit_code ?exit_phase
    message =
  { message; kind; connection; elapsed; exit_code; exit_phase }

let io_error kind message = make_error ~kind message
let other_error message = io_error "Other" message

let elapsed_error () =
  make_error ~kind:"Elapsed" ~elapsed:true "deadline has elapsed"

let connection_error_value arm =
  make_error ~connection:arm (connection_error_display arm)

let error_to_json error =
  let fields =
    [ ("message", J.str error.message) ]
    @ (match error.kind with
       | Some kind -> [ ("kind", J.str kind) ]
       | None -> [])
    @ (match error.connection with
       | Some arm -> [ ("connection_error", J.str (connection_error_name arm)) ]
       | None -> [])
    @ (if error.elapsed then [ ("elapsed", J.bool true) ] else [])
    @ (match error.exit_code with
       | Some code -> [ ("exit_code", J.int code) ]
       | None -> [])
    @ (match error.exit_phase with
       | Some phase -> [ ("exit_phase", J.str phase) ]
       | None -> [])
  in
  J.obj [ ("ok", J.bool false); ("error", J.obj fields) ]

let ok_value value = J.obj [ ("ok", J.bool true); ("value", value) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]

let io_kind_of_unix_error = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EPIPE -> "BrokenPipe"
  | Unix.ECONNREFUSED -> "ConnectionRefused"
  | Unix.EAGAIN | Unix.EWOULDBLOCK -> "WouldBlock"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.EEXIST -> "AlreadyExists"
  | _ -> "Other"

let unix_error_to_error err =
  io_error (io_kind_of_unix_error err) (Unix.error_message err)

(* ---------- client.rs child_environment ---------- *)

let child_environment_allowlist =
  [ "SYSTEMROOT"; "WINDIR"; "HOME"; "USERPROFILE"; "LOCALAPPDATA";
    "APPDATA"; "TEMP"; "TMP"; "TMPDIR"; "XDG_RUNTIME_DIR";
    "PULSE_SERVER"; "PULSE_COOKIE"; "PIPEWIRE_REMOTE";
    "DBUS_SESSION_BUS_ADDRESS"; "HTTP_PROXY"; "HTTPS_PROXY";
    "ALL_PROXY"; "NO_PROXY"; "SSL_CERT_FILE"; "SSL_CERT_DIR";
    "REQUESTS_CA_BUNDLE"; "CURL_CA_BUNDLE" ]

(* HashMap collect over the filtered vars chained with
   RUNTIME_ENVIRONMENT: later entries win, so the fixed runtime
   settings override any same-named forwarded input, and the
   original key spelling is preserved. *)
let child_environment vars =
  let admitted =
    List.filter
      (fun (key, _) ->
        List.mem (String.uppercase_ascii key) child_environment_allowlist)
      vars
  in
  List.fold_left
    (fun acc (key, value) -> (key, value) :: List.remove_assoc key acc)
    [] (admitted @ W.runtime_environment)
  |> List.rev

let environment_of_current_process () =
  Unix.environment ()
  |> Array.to_list
  |> List.filter_map (fun entry ->
         match String.index_opt entry '=' with
         | Some index ->
             Some
               ( String.sub entry 0 index,
                 String.sub entry (index + 1)
                   (String.length entry - index - 1) )
         | None -> None)

(* ---------- pipe process (utils/pty pipe/process) ---------- *)

type writer_queue = {
  queue : string Queue.t;
  mutex : Mutex.t;
  mutable closed : bool;
  mutable broken : bool;
}

type host = {
  pid : int;
  writer : writer_queue;
  stdout_fd : Unix.file_descr;
  mutable pending : string;
  mutable frame : string;
  mutable stdout_closed : bool;
  exit_mutex : Mutex.t;
  mutable exit_status : int option;
  mutable observed_exit : int option option;
  mutable terminated : bool;
}

let exit_code_of_status = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED _ -> -1

let write_all fd bytes =
  let rec go offset =
    if offset < String.length bytes then begin
      let written =
        Unix.write fd (Bytes.unsafe_of_string bytes) offset
          (String.length bytes - offset)
      in
      if written = 0 then raise (Unix.Unix_error (Unix.EPIPE, "write", ""));
      go (offset + written)
    end
  in
  go 0

(* Writer task: drains the 128-deep channel into child stdin;
   write errors are discarded exactly as upstream discards them
   (the reader side surfaces helper loss), and the fd closes
   once the channel closes and empties. *)
let writer_loop writer fd =
  let rec loop () =
    Mutex.lock writer.mutex;
    let next =
      if not (Queue.is_empty writer.queue) then Some (Queue.pop writer.queue)
      else None
    in
    let closed = writer.closed in
    Mutex.unlock writer.mutex;
    match next with
    | Some bytes ->
        if not writer.broken then begin
          match write_all fd bytes with
          | () -> ()
          | exception Unix.Unix_error _ -> writer.broken <- true
        end;
        loop ()
    | None ->
        if closed then begin
          (try Unix.close fd with Unix.Unix_error _ -> ())
        end
        else begin
          Thread.delay 0.001;
          loop ()
        end
  in
  loop ()

(* stderr is drained and discarded, never logged: untyped child
   output may carry SDP or native error text. *)
let stderr_drain_loop fd =
  let buffer = Bytes.create stdout_chunk_bytes in
  let rec loop () =
    match Unix.read fd buffer 0 stdout_chunk_bytes with
    | 0 -> ()
    | _ -> loop ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
    | exception Unix.Unix_error _ -> ()
  in
  loop ();
  try Unix.close fd with Unix.Unix_error _ -> ()

let waiter_loop host =
  let code =
    match Unix.waitpid [] host.pid with
    | _, status -> exit_code_of_status status
    | exception Unix.Unix_error _ -> -1
  in
  Mutex.lock host.exit_mutex;
  host.exit_status <- Some code;
  Mutex.unlock host.exit_mutex

let has_exited host =
  Mutex.lock host.exit_mutex;
  let exited = host.exit_status <> None in
  Mutex.unlock host.exit_mutex;
  exited

let exit_code host =
  Mutex.lock host.exit_mutex;
  let code = host.exit_status in
  Mutex.unlock host.exit_mutex;
  code

(* oneshot exit receiver with a deadline: Ok code, or Elapsed. *)
let wait_exit host timeout_secs =
  let deadline = Unix.gettimeofday () +. timeout_secs in
  let rec poll () =
    match exit_code host with
    | Some code -> Ok code
    | None ->
        if Unix.gettimeofday () >= deadline then Error (elapsed_error ())
        else begin
          Thread.delay 0.002;
          poll ()
        end
  in
  poll ()

let close_stdin host =
  Mutex.lock host.writer.mutex;
  host.writer.closed <- true;
  Mutex.unlock host.writer.mutex

(* terminate: SIGKILL the whole process group (the child leads
   its own group), abort the I/O tasks, leave the waiter to
   reap.  Idempotent; also the drop guard. *)
let terminate host =
  if not host.terminated then begin
    host.terminated <- true;
    (match Unix.kill (-host.pid) Sys.sigkill with
     | () -> ()
     | exception Unix.Unix_error _ -> (
         match Unix.kill host.pid Sys.sigkill with
         | () -> ()
         | exception Unix.Unix_error _ -> ()));
    close_stdin host
  end

let drop_host host = terminate host

(* Enqueue one frame.  Blocking send waits for channel space
   until the deadline; try_send is begin_audio_controls. *)
let enqueue host bytes ~deadline ~try_only =
  let rec attempt () =
    Mutex.lock host.writer.mutex;
    let result =
      if host.writer.closed then `Closed
      else if Queue.length host.writer.queue < writer_channel_capacity then begin
        Queue.push bytes host.writer.queue;
        `Sent
      end
      else `Full
    in
    Mutex.unlock host.writer.mutex;
    match result with
    | `Sent -> Ok ()
    | `Closed -> Error `Closed
    | `Full ->
        if try_only then Error `Full
        else if Unix.gettimeofday () >= deadline then Error `Elapsed
        else begin
          Thread.delay 0.001;
          attempt ()
        end
  in
  attempt ()

(* MessageReader over the real stdout pipe: at most one 8KiB
   chunk plus one bounded partial frame retained, partial input
   survives a deadline exactly as cancellation retains it. *)
let next_message host ~deadline =
  let rec fill target =
    if String.length host.frame >= target then Ok ()
    else if host.pending <> "" then begin
      let take =
        min (target - String.length host.frame) (String.length host.pending)
      in
      host.frame <- host.frame ^ String.sub host.pending 0 take;
      host.pending <-
        String.sub host.pending take (String.length host.pending - take);
      fill target
    end
    else if host.stdout_closed then
      Error (io_error "UnexpectedEof" "voice helper output closed")
    else begin
      let remaining = deadline -. Unix.gettimeofday () in
      if remaining <= 0.0 then Error (elapsed_error ())
      else
        match Unix.select [ host.stdout_fd ] [] [] remaining with
        | [], _, _ -> Error (elapsed_error ())
        | _ :: _, _, _ -> (
            let buffer = Bytes.create stdout_chunk_bytes in
            match Unix.read host.stdout_fd buffer 0 stdout_chunk_bytes with
            | 0 ->
                host.stdout_closed <- true;
                Error
                  (io_error "UnexpectedEof" "voice helper output closed")
            | count ->
                if count > stdout_chunk_bytes then
                  Error (other_error "invalid voice helper output chunk")
                else begin
                  host.pending <- Bytes.sub_string buffer 0 count;
                  fill target
                end
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> fill target
            | exception Unix.Unix_error (err, _, _) ->
                Error (unix_error_to_error err))
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> fill target
        | exception Unix.Unix_error (err, _, _) ->
            Error (unix_error_to_error err)
    end
  in
  let rec loop () =
    let target_result =
      if String.length host.frame >= 4 then
        match W.decode_frame host.frame with
        | Error message -> Error (other_error message)
        | Ok _ ->
            Ok
              (((Char.code host.frame.[0] lsl 24)
                lor (Char.code host.frame.[1] lsl 16)
                lor (Char.code host.frame.[2] lsl 8)
                lor Char.code host.frame.[3])
               + 4)
      else Ok 4
    in
    match target_result with
    | Error _ as e -> e
    | Ok target -> (
        match fill target with
        | Error _ as e -> e
        | Ok () -> (
            match W.decode_frame host.frame with
            | Error message -> Error (other_error message)
            | Ok (Some message) ->
                host.frame <- "";
                Ok message
            | Ok None -> loop ()))
  in
  loop ()

(* next_response: on stdout EOF wait briefly for the exit
   status, record the observed exit and its stage phase, and
   surface the EOF; never the child's stderr or SDP. *)
let next_response host ~deadline =
  match next_message host ~deadline with
  | Ok message -> Ok message
  | Error error when error.kind = Some "UnexpectedEof" ->
      let observed =
        match host.observed_exit with
        | Some status -> status
        | None ->
            let status =
              match wait_exit host exit_observation_secs with
              | Ok code -> Some code
              | Error _ -> None
            in
            host.observed_exit <- Some status;
            status
      in
      let phase =
        Option.bind observed (fun code ->
            Option.map helper_exit_stage_name
              (W.helper_exit_stage_of_code code))
      in
      Error
        { error with
          exit_code = observed;
          exit_phase = phase }
  | Error _ as e -> e

(* request: one deadline covers the writer send and the
   response wait, as upstream's timeout wraps both. *)
let request_with_deadline host message deadline =
  match W.encode_frame message with
  | Error message -> Error (other_error message)
  | Ok frame -> (
      match enqueue host frame ~deadline ~try_only:false with
      | Error `Closed -> Error (other_error "voice helper input closed")
      | Error `Full -> Error (other_error "voice helper input closed")
      | Error `Elapsed -> Error (elapsed_error ())
      | Ok () -> next_response host ~deadline)

let request host message timeout_secs =
  request_with_deadline host message (Unix.gettimeofday () +. timeout_secs)

let exchange host request_message expected timeout_secs =
  match request host request_message timeout_secs with
  | Ok response when response = expected -> Ok ()
  | Ok _ -> Error (other_error "unexpected voice helper response")
  | Error _ as e -> e

(* ---------- VoiceHost operations (client.rs) ---------- *)

let open_devices host selection =
  exchange host (W.Open_devices selection) W.Devices_opened deadline_secs

let list_devices host kind =
  match request host (W.List_devices kind) deadline_secs with
  | Ok (W.Device_list devices) -> Ok devices
  | Ok _ -> Error (other_error "unexpected voice helper response")
  | Error _ as e -> e

let set_audio_controls host controls =
  exchange host (W.Set_audio_controls controls) W.Audio_controls_applied
    deadline_secs

(* Enqueue synchronously; the returned ack wait owns only the
   acknowledgement, never a facade control lock. *)
let begin_audio_controls host controls =
  match W.encode_frame (W.Set_audio_controls controls) with
  | Error message -> Error (other_error message)
  | Ok frame -> (
      let deadline = Unix.gettimeofday () +. deadline_secs in
      match enqueue host frame ~deadline ~try_only:true with
      | Error _ -> Error (other_error "voice helper input unavailable")
      | Ok () ->
          Ok
            (fun () ->
              match next_response host ~deadline with
              | Ok W.Audio_controls_applied -> Ok ()
              | Ok _ ->
                  Error (other_error "unexpected voice helper response")
              | Error _ as e -> e))

let inspect_audio host =
  match request host W.Inspect_audio deadline_secs with
  | Ok (W.Audio_state_msg state) -> Ok state
  | Ok _ -> Error (other_error "unexpected voice helper response")
  | Error _ as e -> e

let start_transport ?(timeout_secs = deadline_secs)
    ?(transport_timeout_secs = transport_deadline_secs) host lock_path =
  match request host (W.Claim_voice { lock_path }) timeout_secs with
  | Ok W.Voice_claimed -> (
      match request host W.Start_transport transport_timeout_secs with
      | Ok (W.Offer sdp) -> Ok sdp
      | Ok _ -> Error (other_error "unexpected voice helper response")
      | Error _ as e -> e)
  | Ok _ -> Error (other_error "unexpected voice claim response")
  | Error error when error.elapsed ->
      Error (connection_error_value Voice_in_use)
  | Error _ as e -> e

let apply_answer_message ?(timeout_secs = transport_deadline_secs) host answer =
  match request host answer timeout_secs with
  | Ok W.Transport_timed_out ->
      terminate host;
      (* A lost exit notification or failed cleanup is not
         retryable: the exit wait's own error propagates. *)
      (match wait_exit host deadline_secs with
       | Ok _ -> Error (connection_error_value Negotiation_timed_out)
       | Error _ as e -> e)
  | Ok W.Transport_ready -> Ok ()
  | Ok _ -> Error (other_error "unexpected voice helper response")
  | Error _ as e -> e

let apply_answer host sdp =
  apply_answer_message host (W.Apply_answer { sdp; bootstrap = None })

let initialize_runtime host =
  exchange host W.Initialize_runtime W.Runtime_ready
    runtime_initialization_deadline_secs

let close host =
  let result = exchange host W.Close W.Closed deadline_secs in
  (match result with Error _ -> terminate host | Ok () -> ());
  let code_result =
    match host.observed_exit with
    | Some (Some code) -> Ok code
    | Some None ->
        Error (other_error "voice helper exit status unavailable")
    | None -> wait_exit host deadline_secs
  in
  match (result, code_result) with
  | Error _ as e, _ -> e
  | Ok (), (Error _ as e) -> e
  | Ok (), Ok code ->
      if code = 0 then Ok ()
      else Error (other_error "voice helper failed during shutdown")

(* ---------- VoiceHost::connect ---------- *)

let helper_name target_os =
  if target_os = "windows" then "codex-voice-host.exe"
  else "codex-voice-host"

(* linux_alsa.rs PLUGIN_DIRECTORIES (x86_64 cfg spelling) and
   plugin_directory: first fixed system path that is a
   directory; caller-provided directories stay excluded. *)
let alsa_plugin_candidates =
  [ "/usr/lib/x86_64-linux-gnu/alsa-lib"; "/usr/lib64/alsa-lib";
    "/usr/lib/alsa-lib" ]

let plugin_directory candidates =
  List.find_opt
    (fun path ->
      match Unix.stat path with
      | st -> st.Unix.st_kind = Unix.S_DIR
      | exception Unix.Unix_error _ -> false)
    candidates

let spawn_helper ~path ~root ~environment =
  let stdin_r, stdin_w = Unix.pipe () in
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  let env_array =
    environment
    |> List.map (fun (key, value) -> key ^ "=" ^ value)
    |> Array.of_list
  in
  match Unix.fork () with
  | 0 ->
      (* Child: own process group, package root as cwd, pipes
         as stdio, then exec.  Only async-signal-safe-shaped
         calls between fork and exec. *)
      (try
         ignore (Unix.setsid ());
         Unix.chdir root;
         Unix.dup2 stdin_r Unix.stdin;
         Unix.dup2 stdout_w Unix.stdout;
         Unix.dup2 stderr_w Unix.stderr;
         List.iter
           (fun fd -> try Unix.close fd with Unix.Unix_error _ -> ())
           [ stdin_r; stdin_w; stdout_r; stdout_w; stderr_r; stderr_w ];
         Unix.execve path [| path |] env_array
       with _ -> ());
      Unix._exit 127
  | pid ->
      List.iter Unix.close [ stdin_r; stdout_w; stderr_w ];
      let writer =
        { queue = Queue.create (); mutex = Mutex.create ();
          closed = false; broken = false }
      in
      let host =
        { pid; writer; stdout_fd = stdout_r; pending = ""; frame = "";
          stdout_closed = false; exit_mutex = Mutex.create ();
          exit_status = None; observed_exit = None; terminated = false }
      in
      ignore (Thread.create (fun () -> writer_loop writer stdin_w) ());
      ignore (Thread.create (fun () -> stderr_drain_loop stderr_r) ());
      ignore (Thread.create (fun () -> waiter_loop host) ());
      host
  | exception Unix.Unix_error (err, _, _) ->
      List.iter
        (fun fd -> try Unix.close fd with Unix.Unix_error _ -> ())
        [ stdin_r; stdin_w; stdout_r; stdout_w; stderr_r; stderr_w ];
      raise (Unix.Unix_error (err, "fork", ""))

let canonicalize path =
  match Unix.realpath path with
  | resolved -> Ok resolved
  | exception Unix.Unix_error (err, _, _) -> Error (unix_error_to_error err)

let connect ?(target_os = "linux") ?vars ~package_dir ~build_commit () =
  match canonicalize package_dir with
  | Error _ as e -> e
  | Ok root -> (
      let path =
        root ^ "/codex-resources/voice/bin/" ^ helper_name target_os
      in
      match canonicalize path with
      | Error _ as e -> e
      | Ok resolved when resolved <> path ->
          Error
            (other_error "voice helper must be inside the physical package")
      | Ok _ -> (
          let vars =
            match vars with
            | Some vars -> vars
            | None -> environment_of_current_process ()
          in
          let environment = child_environment vars in
          let environment =
            if target_os = "linux" then
              match plugin_directory alsa_plugin_candidates with
              | Some directory ->
                  ("ALSA_PLUGIN_DIR", directory)
                  :: List.remove_assoc "ALSA_PLUGIN_DIR" environment
              | None -> environment
            else environment
          in
          match spawn_helper ~path ~root ~environment with
          | exception Unix.Unix_error (err, _, _) ->
              Error (unix_error_to_error err)
          | host -> (
              (* Startup-linked native libraries load before the
                 helper can acknowledge Hello. *)
              match
                exchange host
                  (W.Hello { protocol = 1; build_commit })
                  W.Ready runtime_initialization_deadline_secs
              with
              | Ok () -> Ok host
              | Error _ as e ->
                  terminate host;
                  e)))

(* ---------- JSON boundary ---------- *)

let field name j = J.get name j

let string_field name j = J.get_string name j

let bool_field default name j =
  match field name j with Some (J.Bool b) -> b | _ -> default

let controls_of_json j =
  let obj = match field "controls" j with Some c -> c | None -> j in
  { W.microphone_muted =
      bool_field false "microphoneMuted" obj
      || bool_field false "microphone_muted" obj;
    speaker_suppressed =
      bool_field false "speakerSuppressed" obj
      || bool_field false "speaker_suppressed" obj }

let selection_of_json j =
  let obj = match field "selection" j with Some s -> s | None -> j in
  { W.microphone = string_field "microphone" obj;
    speaker = string_field "speaker" obj;
    channel =
      (match field "channel" obj with
       | Some (J.Arr items) ->
           Some
             (List.filter_map
                (function
                  | J.Num raw -> int_of_string_opt raw | _ -> None)
                items)
       | _ -> None) }

let kind_of_json j =
  let raw =
    match j with
    | J.Str s -> s
    | J.Obj _ -> Option.value (string_field "kind" j) ~default:"input"
    | _ -> "input"
  in
  if String.lowercase_ascii raw = "output" then W.Output_device
  else W.Input_device

let device_to_json device =
  J.obj
    [ ("name", J.str device.W.device_name);
      ("channels", J.int device.W.channels);
      ("isDefault", J.bool device.W.is_default) ]

(* One live host per supplied package identity, so the JSON
   adapters (and the voice-media fallback) share the owned
   process exactly as the facade shares one VoiceHost. *)
let live_host : (string * host) option ref = ref None

let host_for_state state =
  match string_field "package_dir" state with
  | None -> Error (other_error "voice helper package_dir unavailable")
  | Some package_dir -> (
      let build_commit =
        Option.value (string_field "build_commit" state) ~default:""
      in
      let target_os =
        Option.value (string_field "target_os" state) ~default:"linux"
      in
      let key = package_dir ^ "\000" ^ build_commit ^ "\000" ^ target_os in
      match !live_host with
      | Some (live_key, host) when live_key = key && not (has_exited host) ->
          Ok host
      | _ -> (
          (match !live_host with
           | Some (_, old) -> terminate old
           | None -> ());
          live_host := None;
          match connect ~target_os ~package_dir ~build_commit () with
          | Ok host ->
              live_host := Some (key, host);
              Ok host
          | Error _ as e -> e))

let with_host state f =
  match host_for_state state with
  | Error error -> error_to_json error
  | Ok host -> (
      match f host with
      | Ok value -> ok_value value
      | Error error -> error_to_json error)

let state_of params =
  List.find_map
    (fun j ->
      match j with
      | J.Obj _ -> (
          match field "self" j with
          | Some state -> Some state
          | None -> (
              match field "state" j with
              | Some state -> Some state
              | None ->
                  (* A bare state object carrying its package. *)
                  if field "package_dir" j <> None then Some j
                  else None))
      | _ -> None)
    params
  |> Option.value ~default:(J.obj [])

let connect_json ~state =
  let state = state_of [ state ] in
  with_host state (fun host ->
      Ok
        (J.obj
           [ ("pid", J.int host.pid);
             ("connected", J.bool true) ]))

let child_environment_json ~vars =
  let vars =
    match vars with
    | J.Obj fields ->
        List.filter_map
          (fun (key, value) ->
            match value with J.Str value -> Some (key, value) | _ -> None)
          fields
    | J.Arr items ->
        List.filter_map
          (function
            | J.Arr [ J.Str key; J.Str value ] -> Some (key, value)
            | _ -> None)
          items
    | _ -> environment_of_current_process ()
  in
  (* Names only across the boundary: forwarded values may carry
     proxy credentials. *)
  ok_value
    (J.obj
       [ ( "keys",
           J.arr
             (child_environment vars
              |> List.map fst |> List.sort String.compare
              |> List.map J.str) ) ])

let initialize_runtime_json ~state =
  with_host (state_of [ state ]) (fun host ->
      match initialize_runtime host with
      | Ok () -> Ok (J.obj [ ("initialized", J.bool true) ])
      | Error _ as e -> e)

let list_devices_json ~state ~kind =
  with_host (state_of [ state; kind ]) (fun host ->
      match list_devices host (kind_of_json kind) with
      | Ok devices ->
          Ok
            (J.obj
               [ ("devices", J.arr (List.map device_to_json devices)) ])
      | Error _ as e -> e)

let set_audio_controls_json ~state ~controls =
  with_host (state_of [ state; controls ]) (fun host ->
      match set_audio_controls host (controls_of_json controls) with
      | Ok () -> Ok (J.obj [ ("applied", J.bool true) ])
      | Error _ as e -> e)

let begin_audio_controls_json ~state ~controls =
  with_host (state_of [ state; controls ]) (fun host ->
      match begin_audio_controls host (controls_of_json controls) with
      | Error _ as e -> e
      | Ok await_ack -> (
          match await_ack () with
          | Ok () -> Ok (J.obj [ ("applied", J.bool true) ])
          | Error _ as e -> e))

let inspect_audio_json ~state =
  with_host (state_of [ state ]) (fun host ->
      match inspect_audio host with
      | Ok audio_state ->
          Ok
            (J.obj
               [ ("microphonePeak", J.int audio_state.W.microphone_peak);
                 ("speakerPeak", J.int audio_state.W.speaker_peak) ])
      | Error _ as e -> e)

let open_devices_json ~state ~selection =
  with_host (state_of [ state; selection ]) (fun host ->
      match open_devices host (selection_of_json selection) with
      | Ok () -> Ok (J.obj [ ("opened", J.bool true) ])
      | Error _ as e -> e)

let start_transport_json ~state =
  let state = state_of [ state ] in
  with_host state (fun host ->
      let lock_path =
        Option.value (string_field "lock_path" state) ~default:""
      in
      match start_transport host lock_path with
      | Ok sdp ->
          (* SDP carries ICE credentials: length only. *)
          Ok
            (J.obj
               [ ("sdp_length", J.int (String.length sdp));
                 ("sdp", J.str "SessionDescription([REDACTED])") ])
      | Error _ as e -> e)

let apply_answer_json ~state ~answer =
  let state = state_of [ state; answer ] in
  with_host state (fun host ->
      let sdp =
        match answer with
        | J.Str sdp -> sdp
        | J.Obj _ -> Option.value (string_field "sdp" answer) ~default:""
        | _ -> ""
      in
      match W.session_description_of_string sdp with
      | Error message -> Error (other_error message)
      | Ok sdp -> (
          let bootstrap =
            match field "bootstrap" answer with
            | Some bootstrap ->
                Some
                  { W.thread_id =
                      Option.value (string_field "thread_id" bootstrap)
                        ~default:"";
                    model =
                      Option.value (string_field "model" bootstrap)
                        ~default:"" }
            | None -> None
          in
          match
            apply_answer_message host
              (W.Apply_answer { sdp; bootstrap })
          with
          | Ok () -> Ok (J.obj [ ("ready", J.bool true) ])
          | Error _ as e -> e))

let close_json ~state =
  let state = state_of [ state ] in
  match host_for_state state with
  | Error error -> error_to_json error
  | Ok host ->
      let result = close host in
      live_host := None;
      (match result with
       | Ok () -> ok_unit
       | Error error -> error_to_json error)

let terminate_json ~state =
  let state = state_of [ state ] in
  match host_for_state state with
  | Error error -> error_to_json error
  | Ok host ->
      terminate host;
      (match wait_exit host deadline_secs with
       | Ok code ->
           live_host := None;
           ok_value (J.obj [ ("exit_code", J.int code) ])
       | Error error -> error_to_json error)

let connection_error_json ~name =
  let arm =
    match name with
    | J.Str "VoiceInUse" -> Some Voice_in_use
    | J.Str "NegotiationTimedOut" -> Some Negotiation_timed_out
    | J.Str "Failed" -> Some Failed
    | J.Str "HelperStartup" -> Some Helper_startup
    | J.Str "RuntimeInitialization" -> Some Runtime_initialization
    | J.Str "Transport" -> Some Transport
    | J.Str "AudioDevices" -> Some Audio_devices
    | J.Str "AudioControls" -> Some Audio_controls
    | J.Str "AudioSession" -> Some Audio_session
    | J.Str "Shutdown" -> Some Shutdown
    | _ -> None
  in
  match arm with
  | Some arm ->
      J.obj
        [ ("variant", J.str (connection_error_name arm));
          ("message", J.str (connection_error_display arm)) ]
  | None -> J.Null
