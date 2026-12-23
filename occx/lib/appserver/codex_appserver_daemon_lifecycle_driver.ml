(* Daemon lifecycle driver (T8 appserver, differential fix
   round 2): the executable body behind
   `app-server daemon start|restart|stop|version`, which the
   binary still routes to a stub/error path (stop printed the
   connect error where upstream prints the notRunning JSON).
   Earlier rounds transcribed the lifecycle semantics as plans
   (codex_appserver_daemon_transport_wiring.Daemon,
   codex_appserver_daemon_lifecycle_settings); this module runs
   them: control-socket probe (client.rs probe: websocket over
   the unix socket, initialize, version parsed from userAgent),
   stop/version outputs, start/restart of an already-installed
   managed binary with readiness polling.

   Upstream (openai/codex 52baeae):
   - app-server-daemon/src/lib.rs Daemon::run/stop/version/
     output: exactly one LifecycleOutput JSON object on stdout;
     stop with nothing running -> status notRunning, exit 0;
     a probeable but unmanaged server -> error "app server is
     running but is not managed by codex app-server daemon";
     version probes and reports status running +
     appServerVersion, probe failure propagates the connect
     error ("failed to connect to {socket}" with the OS error
     as cause, client.rs connect).
   - client.rs: CLIENT_NAME "codex_app_server_daemon",
     initialize id 1, title "Codex App Server Daemon",
     CONTROL_SOCKET_RESPONSE_TIMEOUT 2s, parse_version_from_
     user_agent splits on '/' then whitespace.
   - Paths: socket $CODEX_HOME/app-server-control/
     app-server-control.sock, managed binary $CODEX_HOME/
     packages/app-server-daemon/current/bin/codex, pid file
     beside the socket.

   Scope note: managed install/update machinery (downloading
   or copying a release into packages/app-server-daemon) is
   the install track; start/restart here require the managed
   binary to exist and otherwise report the upstream-shaped
   error naming the missing path.  Bootstrap/update/remote-control arms landed in fix round 4
   (root dispatch still routes only the four lifecycle arms).

   Integrator wiring (root-owned, bin/main): dispatch
   app-server daemon {start,restart,stop,version} to
   [run_command] and print outcome.stdout / outcome.stderr,
   exit outcome.exit_code. *)

module J = Codex_json
module Daemon = Codex_appserver_daemon_transport_wiring.Daemon

type command =
  | Start
  | Restart
  | Stop
  | Version
  | Bootstrap
  | Update
  | Enable_remote_control
  | Disable_remote_control

type outcome = { stdout : string; stderr : string; exit_code : int }

let socket_path ~codex_home =
  Filename.concat
    (Filename.concat codex_home "app-server-control")
    "app-server-control.sock"

let managed_codex_path ~codex_home =
  Filename.concat
    (Filename.concat
       (Filename.concat
          (Filename.concat codex_home "packages")
          "app-server-daemon")
       "current")
    (Filename.concat "bin" "codex")

let pid_file_path ~codex_home =
  Filename.concat
    (Filename.concat codex_home "app-server-control")
    "app-server.pid"

(* ---------- websocket client probe (client.rs) ---------- *)

let base64_encode input =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length input + 2) / 3 * 4) in
  let n = String.length input in
  let rec loop i =
    if i < n then begin
      let a = Char.code input.[i] in
      let b = if i + 1 < n then Char.code input.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code input.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then alphabet.[c land 63] else '=');
      loop (i + 3)
    end
  in
  loop 0;
  Buffer.contents buf

let read_exact fd buf offset length =
  let rec loop got =
    if got >= length then true
    else
      match Unix.read fd buf (offset + got) (length - got) with
      | 0 -> false
      | n -> loop (got + n)
      | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> false
      | exception Unix.Unix_error (Unix.EWOULDBLOCK, _, _) -> false
  in
  loop 0

let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec loop sent =
    if sent < Bytes.length bytes then
      let n =
        Unix.write fd bytes sent (Bytes.length bytes - sent)
      in
      loop (sent + n)
  in
  loop 0

(* client frame: FIN + text, masked (RFC 6455 client side) *)
let send_text_frame fd payload =
  let len = String.length payload in
  let mask = Bytes.of_string "\x12\x34\x56\x78" in
  let header =
    if len < 126 then
      Bytes.of_string
        (String.make 1 '\x81' ^ String.make 1 (Char.chr (0x80 lor len)))
    else if len < 65536 then
      let b = Bytes.create 4 in
      Bytes.set b 0 '\x81';
      Bytes.set b 1 '\xfe';
      Bytes.set b 2 (Char.chr (len lsr 8));
      Bytes.set b 3 (Char.chr (len land 0xff));
      b
    else
      let b = Bytes.create 10 in
      Bytes.set b 0 '\x81';
      Bytes.set b 1 '\xff';
      for i = 0 to 7 do
        Bytes.set b (2 + i)
          (Char.chr ((len lsr (8 * (7 - i))) land 0xff))
      done;
      b
  in
  let masked = Bytes.of_string payload in
  Bytes.iteri
    (fun i c ->
      Bytes.set masked i
        (Char.chr
           (Char.code c
           lxor Char.code (Bytes.get mask (i mod 4)))))
    masked;
  ignore (Unix.write fd header 0 (Bytes.length header));
  ignore (Unix.write fd mask 0 4);
  ignore (Unix.write fd masked 0 (Bytes.length masked))

let read_text_frame fd : string option =
  let header = Bytes.create 2 in
  if not (read_exact fd header 0 2) then None
  else
    let opcode = Char.code (Bytes.get header 0) land 0x0f in
    let masked = Char.code (Bytes.get header 1) land 0x80 <> 0 in
    let len0 = Char.code (Bytes.get header 1) land 0x7f in
    let len =
      if len0 < 126 then len0
      else if len0 = 126 then begin
        let ext = Bytes.create 2 in
        if read_exact fd ext 0 2 then
          (Char.code (Bytes.get ext 0) lsl 8)
          lor Char.code (Bytes.get ext 1)
        else -1
      end
      else begin
        let ext = Bytes.create 8 in
        if read_exact fd ext 0 8 then
          let acc = ref 0 in
          Bytes.iter
            (fun c -> acc := (!acc lsl 8) lor Char.code c)
            ext;
          !acc
        else -1
      end
    in
    if len < 0 then None
    else
      let mask =
        if masked then begin
          let m = Bytes.create 4 in
          if read_exact fd m 0 4 then Some m else None
        end
        else Some (Bytes.create 0)
      in
      match mask with
      | None -> None
      | Some mask ->
          let payload = Bytes.create len in
          if len > 0 && not (read_exact fd payload 0 len) then None
          else begin
            if masked then
              Bytes.iteri
                (fun i c ->
                  Bytes.set payload i
                    (Char.chr
                       (Char.code c
                       lxor Char.code (Bytes.get mask (i mod 4)))))
                payload;
            if opcode = 1 || opcode = 2 then
              Some (Bytes.to_string payload)
            else None
          end

type probe_error =
  | Connect_failed of string (* OS error wording *)
  | Probe_failed of string

let os_error_wording = function
  | Unix.ENOENT -> "No such file or directory (os error 2)"
  | Unix.ECONNREFUSED -> "Connection refused (os error 111)"
  | Unix.EACCES -> "Permission denied (os error 13)"
  | err -> Unix.error_message err

let parse_version_from_user_agent user_agent =
  match String.index_opt user_agent '/' with
  | None -> Error "app-server user-agent omitted version separator"
  | Some i ->
      let rest =
        String.sub user_agent (i + 1)
          (String.length user_agent - i - 1)
      in
      let version =
        match String.index_opt rest ' ' with
        | Some j -> String.sub rest 0 j
        | None -> rest
      in
      if version = "" then
        Error "app-server user-agent omitted version"
      else Ok version

(* client::probe: connect, ws upgrade ws://localhost/,
   initialize id 1, initialized notification, close. *)
let probe ~cli_version socket : (string, probe_error) result =
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 2.0;
  Unix.setsockopt_float fd Unix.SO_SNDTIMEO 2.0;
  let finish result =
    (try Unix.close fd with _ -> ());
    result
  in
  match Unix.connect fd (Unix.ADDR_UNIX socket) with
  | exception Unix.Unix_error (err, _, _) ->
      finish (Error (Connect_failed (os_error_wording err)))
  | () -> (
      let key =
        base64_encode
          (String.init 16 (fun i -> Char.chr (0x41 + i)))
      in
      write_all fd
        (Printf.sprintf
           "GET / HTTP/1.1\r\nHost: localhost\r\nUpgrade: \
            websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \
            %s\r\nSec-WebSocket-Version: 13\r\n\r\n"
           key);
      (* read upgrade response headers *)
      let buf = Buffer.create 512 in
      let byte = Bytes.create 1 in
      let rec read_headers () =
        let contents = Buffer.contents buf in
        if
          String.length contents >= 4
          && String.sub contents (String.length contents - 4) 4
             = "\r\n\r\n"
        then contents
        else if Buffer.length buf > 16384 then contents
        else
          match Unix.read fd byte 0 1 with
          | 0 -> contents
          | _ ->
              Buffer.add_bytes buf byte;
              read_headers ()
          | exception Unix.Unix_error _ -> contents
      in
      let headers = read_headers () in
      if
        not
          (String.length headers >= 12
          && String.sub headers 9 3 = "101")
      then
        finish
          (Error
             (Probe_failed
                (Printf.sprintf "failed to upgrade %s" socket)))
      else begin
        let initialize =
          J.to_string
            (J.Object
               [
                 ("id", J.int 1);
                 ("method", J.String "initialize");
                 ( "params",
                   J.Object
                     [
                       ( "clientInfo",
                         J.Object
                           [
                             ( "name",
                               J.String "codex_app_server_daemon" );
                             ( "title",
                               J.String "Codex App Server Daemon" );
                             ("version", J.String cli_version);
                           ] );
                     ] );
               ])
        in
        send_text_frame fd initialize;
        let rec await_response () =
          match read_text_frame fd with
          | None ->
              Error
                (Probe_failed
                   "app-server closed the control socket")
          | Some payload -> (
              match J.parse payload with
              | Ok json when J.find "id" json = Some (J.Number "1") -> (
                  match J.find "result" json with
                  | Some result -> (
                      match J.string_field "userAgent" result with
                      | Some user_agent -> (
                          match
                            parse_version_from_user_agent user_agent
                          with
                          | Ok version -> Ok version
                          | Error message ->
                              Error (Probe_failed message))
                      | None ->
                          Error
                            (Probe_failed
                               "failed to parse initialize response"))
                  | None ->
                      Error
                        (Probe_failed
                           "failed to parse initialize response"))
              | _ -> await_response ())
        in
        let result = await_response () in
        (match result with
        | Ok _ ->
            send_text_frame fd
              (J.to_string
                 (J.Object
                    [ ("method", J.String "initialized") ]))
        | Error _ -> ());
        finish result
      end)

(* ---------- lifecycle commands ---------- *)

let lifecycle_outcome ~codex_home ~cli_version ~status ~backend
    ~app_server_version =
  let output : Daemon.lifecycle_output =
    {
      status;
      backend;
      pid = None;
      managed_codex_path = managed_codex_path ~codex_home;
      managed_codex_version = None;
      socket_path = socket_path ~codex_home;
      cli_version = Some cli_version;
      app_server_version;
    }
  in
  {
    stdout = J.to_string (Daemon.lifecycle_output_json output) ^ "\n";
    stderr = "";
    exit_code = 0;
  }

let error_outcome message =
  { stdout = ""; stderr = "Error: " ^ message ^ "\n"; exit_code = 1 }

let read_pid ~codex_home =
  try
    let ic = open_in (pid_file_path ~codex_home) in
    let line = input_line ic in
    close_in ic;
    int_of_string_opt (String.trim line)
  with _ -> None

let pid_alive pid =
  try
    Unix.kill pid 0;
    true
  with Unix.Unix_error (Unix.ESRCH, _, _) -> false
  | Unix.Unix_error (Unix.EPERM, _, _) -> true
  | _ -> false

let managed_running ~codex_home =
  match read_pid ~codex_home with
  | Some pid -> pid_alive pid
  | None -> false

let stop_managed ~codex_home =
  match read_pid ~codex_home with
  | Some pid when pid_alive pid ->
      (try Unix.kill pid Sys.sigterm with _ -> ());
      let deadline = Unix.gettimeofday () +. 10.0 in
      while pid_alive pid && Unix.gettimeofday () < deadline do
        Unix.sleepf 0.05
      done;
      if pid_alive pid then
        (try Unix.kill pid Sys.sigkill with _ -> ());
      (try Unix.unlink (pid_file_path ~codex_home) with _ -> ());
      (try Unix.unlink (socket_path ~codex_home) with _ -> ())
  | _ -> ()

(* prepare_install::prepare (InstallMode::Missing) failure
   wordings, verbatim: an existing but incomplete [current]
   selection goes through ensure_managed_codex_bin; no selection
   and no complete local CLI package (install-context
   CodexPackageLayout::from_exe: exe under bin/ or resources/
   with codex-package.json at the package root) is the
   standalone-installer error.  Installing from a complete
   local package is the install machinery (blocked-live). *)
let local_package_dir () =
  let exe = Sys.executable_name in
  let exe =
    if Filename.is_relative exe then
      Filename.concat (Sys.getcwd ()) exe
    else exe
  in
  let exe_dir = Filename.dirname exe in
  let package_dir =
    match Filename.basename exe_dir with
    | "bin" -> Some (Filename.dirname exe_dir)
    | "resources" -> Some (Filename.dirname exe_dir)
    | _ -> None
  in
  match package_dir with
  | Some dir
    when Sys.file_exists (Filename.concat dir "codex-package.json") ->
      Some dir
  | _ -> None

let prepare_missing_error ~codex_home =
  let managed = managed_codex_path ~codex_home in
  let current =
    Filename.concat
      (Filename.concat
         (Filename.concat codex_home "packages")
         "app-server-daemon")
      "current"
  in
  let current_exists =
    match Unix.lstat current with
    | _ -> true
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> false
    | exception Unix.Unix_error _ -> true
  in
  if current_exists then
    Printf.sprintf
      "daemon executable not found at %s; run `codex app-server \
       daemon update --from-cli` from a complete CLI package to \
       repair and pin the daemon"
      managed
  else
    match local_package_dir () with
    | Some _ ->
        "daemon package installation from the local CLI package \
         is not yet implemented"
    | None ->
        "this CLI has no complete local package; install a \
         packaged Codex CLI or use the standalone installer"

let start_managed ~codex_home ~cli_version =
  let managed = managed_codex_path ~codex_home in
  if not (Sys.file_exists managed) then
    Error (prepare_missing_error ~codex_home)
  else begin
    let control_dir =
      Filename.concat codex_home "app-server-control"
    in
    (try Unix.mkdir control_dir 0o755 with _ -> ());
    (try Unix.unlink (socket_path ~codex_home) with _ -> ());
    let log_path = Filename.concat control_dir "app-server.log" in
    let log_fd =
      Unix.openfile log_path
        [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_APPEND ]
        0o644
    in
    let devnull =
      Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0
    in
    let env =
      Array.append (Unix.environment ())
        [| "CODEX_HOME=" ^ codex_home |]
    in
    let pid =
      Unix.create_process_env managed
        [|
          managed;
          "app-server";
          "--listen";
          "unix://" ^ socket_path ~codex_home;
        |]
        env devnull log_fd log_fd
    in
    Unix.close log_fd;
    Unix.close devnull;
    let oc = open_out (pid_file_path ~codex_home) in
    output_string oc (string_of_int pid ^ "\n");
    close_out oc;
    (* wait_until_ready: probe until START_TIMEOUT *)
    let deadline = Unix.gettimeofday () +. 30.0 in
    let rec wait_ready () =
      match probe ~cli_version (socket_path ~codex_home) with
      | Ok version -> Ok version
      | Error _ ->
          if Unix.gettimeofday () >= deadline then
            Error
              (Printf.sprintf
                 "app server did not become ready on %s"
                 (socket_path ~codex_home))
          else begin
            Unix.sleepf 0.1;
            wait_ready ()
          end
    in
    wait_ready ()
  end

(* settings.json (settings.rs DaemonSettings): merged on
   enable/disable-remote-control, pretty JSON, unknown fields
   preserved. *)
let settings_path ~codex_home =
  Filename.concat
    (Filename.concat codex_home "app-server-daemon")
    "settings.json"

let read_settings ~codex_home =
  try
    let ic = open_in_bin (settings_path ~codex_home) in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match J.parse text with
    | Ok (J.Object fields) -> fields
    | _ -> []
  with _ -> []

let write_settings ~codex_home fields =
  let dir = Filename.concat codex_home "app-server-daemon" in
  (try Unix.mkdir dir 0o755 with _ -> ());
  let oc = open_out_bin (settings_path ~codex_home) in
  output_string oc "{\n";
  let rec emit = function
    | [] -> ()
    | [ (key, value) ] ->
        output_string oc
          (Printf.sprintf "  %s: %s\n" (J.to_string (J.String key))
             (J.to_string value))
    | (key, value) :: rest ->
        output_string oc
          (Printf.sprintf "  %s: %s,\n" (J.to_string (J.String key))
             (J.to_string value));
        emit rest
  in
  emit fields;
  output_string oc "}";
  close_out oc

let json_outcome fields =
  {
    stdout = J.to_string (J.Object fields) ^ "\n";
    stderr = "";
    exit_code = 0;
  }

let run_command ~codex_home ~cli_version command : outcome =
  let socket = socket_path ~codex_home in
  match command with
  | Version -> (
      match probe ~cli_version socket with
      | Ok version ->
          lifecycle_outcome ~codex_home ~cli_version
            ~status:Daemon.Status_running
            ~backend:
              (if managed_running ~codex_home then
                 Some Daemon.Backend_pid
               else None)
            ~app_server_version:(Some version)
      | Error (Connect_failed cause) ->
          error_outcome
            (Printf.sprintf "failed to connect to %s\n\nCaused by:\n    %s"
               socket cause)
      | Error (Probe_failed message) -> error_outcome message)
  | Stop ->
      if managed_running ~codex_home then begin
        stop_managed ~codex_home;
        lifecycle_outcome ~codex_home ~cli_version
          ~status:Daemon.Status_stopped
          ~backend:(Some Daemon.Backend_pid)
          ~app_server_version:None
      end
      else if Result.is_ok (probe ~cli_version socket) then
        error_outcome
          "app server is running but is not managed by codex \
           app-server daemon"
      else
        lifecycle_outcome ~codex_home ~cli_version
          ~status:Daemon.Status_not_running ~backend:None
          ~app_server_version:None
  | Start -> (
      match probe ~cli_version socket with
      | Ok version ->
          lifecycle_outcome ~codex_home ~cli_version
            ~status:Daemon.Status_already_running
            ~backend:
              (if managed_running ~codex_home then
                 Some Daemon.Backend_pid
               else None)
            ~app_server_version:(Some version)
      | Error _ -> (
          match start_managed ~codex_home ~cli_version with
          | Ok version ->
              lifecycle_outcome ~codex_home ~cli_version
                ~status:Daemon.Status_started
                ~backend:(Some Daemon.Backend_pid)
                ~app_server_version:(Some version)
          | Error message -> error_outcome message))
  | Bootstrap -> (
      (* bootstrap_locked: prepare_install first (missing package
         wording verbatim), then start and report
         BootstrapOutput; auto_update_enabled from settings
         updater.autoUpdateEnabled (default true) *)
      match probe ~cli_version socket with
      | Ok version ->
          let settings = read_settings ~codex_home in
          let auto_update =
            match List.assoc_opt "updater" settings with
            | Some updater -> (
                match J.bool_field "autoUpdateEnabled" updater with
                | Some value -> value
                | None -> true)
            | None -> true
          in
          let remote_enabled =
            match List.assoc_opt "remoteControlEnabled" settings with
            | Some (J.Bool value) -> value
            | _ -> false
          in
          json_outcome
            [
              ("status", J.String "bootstrapped");
              ("backend", J.String "pid");
              ("autoUpdateEnabled", J.Bool auto_update);
              ("remoteControlEnabled", J.Bool remote_enabled);
              ( "managedCodexPath",
                J.String (managed_codex_path ~codex_home) );
              ("managedCodexVersion", J.Null);
              ("socketPath", J.String socket);
              ("cliVersion", J.String cli_version);
              ("appServerVersion", J.String version);
            ]
      | Error _ -> (
          match start_managed ~codex_home ~cli_version with
          | Ok _version ->
              (* recurse once now that the daemon answers *)
              let settings = read_settings ~codex_home in
              let remote_enabled =
                match
                  List.assoc_opt "remoteControlEnabled" settings
                with
                | Some (J.Bool value) -> value
                | _ -> false
              in
              json_outcome
                [
                  ("status", J.String "bootstrapped");
                  ("backend", J.String "pid");
                  ("autoUpdateEnabled", J.Bool true);
                  ("remoteControlEnabled", J.Bool remote_enabled);
                  ( "managedCodexPath",
                    J.String (managed_codex_path ~codex_home) );
                  ("managedCodexVersion", J.Null);
                  ("socketPath", J.String socket);
                  ("cliVersion", J.String cli_version);
                  ("appServerVersion", J.String _version);
                ]
          | Error message -> error_outcome message))
  | Update ->
      (* manual_update::unsupported when no daemon package is
         selected from the managed releases directory; the
         download/install machinery itself is blocked-live *)
      let running_version =
        match probe ~cli_version socket with
        | Ok version -> Some version
        | Error _ -> None
      in
      json_outcome
        [
          ("status", J.String "unsupported");
          ( "managedCodexPath",
            J.String (managed_codex_path ~codex_home) );
          ("installedVersion", J.Null);
          ( "runningVersion",
            match running_version with
            | Some version -> J.String version
            | None -> J.Null );
          ( "message",
            J.String
              "This command requires a daemon package selected \
               from its managed releases directory." );
        ]
  | Enable_remote_control | Disable_remote_control ->
      let enable = command = Enable_remote_control in
      let settings = read_settings ~codex_home in
      let previous =
        match List.assoc_opt "remoteControlEnabled" settings with
        | Some (J.Bool value) -> Some value
        | _ -> None
      in
      let fields =
        if List.mem_assoc "remoteControlEnabled" settings then
          List.map
            (fun (key, value) ->
              if key = "remoteControlEnabled" then
                (key, J.Bool enable)
              else (key, value))
            settings
        else settings @ [ ("remoteControlEnabled", J.Bool enable) ]
      in
      write_settings ~codex_home fields;
      let status =
        match (enable, previous) with
        | true, Some true -> "alreadyEnabled"
        | true, _ -> "enabled"
        | false, Some false -> "alreadyDisabled"
        | false, _ -> "disabled"
      in
      let app_server_version =
        match probe ~cli_version socket with
        | Ok version -> Some version
        | Error _ -> None
      in
      json_outcome
        ([
           ("status", J.String status);
         ]
        @ (match app_server_version with
           | Some _ -> [ ("backend", J.String "pid") ]
           | None -> [])
        @ [
            ("remoteControlEnabled", J.Bool enable);
            ("socketPath", J.String socket);
            ("cliVersion", J.String cli_version);
          ]
        @ (match app_server_version with
           | Some version -> [ ("appServerVersion", J.String version) ]
           | None -> []))
  | Restart ->
      let was_running = managed_running ~codex_home in
      if was_running then stop_managed ~codex_home;
      (match start_managed ~codex_home ~cli_version with
      | Ok version ->
          lifecycle_outcome ~codex_home ~cli_version
            ~status:
              (if was_running then Daemon.Status_restarted
               else Daemon.Status_started)
            ~backend:(Some Daemon.Backend_pid)
            ~app_server_version:(Some version)
      | Error message -> error_outcome message)
