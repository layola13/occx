(* Daemon pid-update-loop worker (T8 appserver, differential
   fix round 14): the executable body behind
   `app-server daemon pid-update-loop [--restore-release R]`,
   transcribed from app-server-daemon/src/update_loop.rs
   (run/run_with_http/update_once/adopt_managed_updater/
   run_installer_script/fetch_installer_script) and
   manual_update.rs (handle_request/run) at 52baeae.

   Root supply interface (bin/main wiring, one dispatch arm):
     Codex_appserver_daemon_update_loop_worker
       .run_pid_update_loop ~codex_home ~cli_version
       ~restore_release supply
   where [supply.http_get] is the InstallerHttp boundary:
   GET the supplied URL, return exact bytes on a successful
   status, report a non-success status without the body
   (root builds it from its http client factory, mirroring
   RouteAwareClientPool; config/auth/proxy policy stay
   root-owned).  --check-package-ownership is a silent
   success in cli main and needs no worker entry.
   Print outcome.stdout/stderr, exit outcome.exit_code.

   The worker owns the manual-update socket
   (daemon-updater.sock rendezvous -> protected physical
   socket), the initial 5-minute delay, check?/update frames,
   scheduled policy/settings gates, installer fetch/guard/run,
   restart-if-running retries, and managed-updater adoption
   by re-exec.  Windows arms are not transcribed (unix
   partition, as elsewhere in this library). *)

module J = Codex_json
module Driver = Codex_appserver_daemon_lifecycle_driver
module Pid_backend = Codex_appserver_daemon_pid_backend

type installer_response =
  | Success of string
  | Unsuccessful of int

type supply = {
  http_get : string -> (installer_response, string) result;
}

type trigger =
  | Scheduled
  | Manual
  | Restore_production of string

type control = Continue | Stop

let install_url = "https://chatgpt.com/codex/install.sh"
let initial_update_delay = 300.0
let restart_retry_interval = 0.05
let installer_stderr_tail_bytes = 2 * 1024

let terminated = ref false

let contains_substring haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec loop i =
    i + n <= h && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let current_managed_bin daemon =
  Pid_backend.managed_codex_bin ~codex_home:daemon.Driver.codex_home

let is_stable daemon =
  Pid_backend.is_stable_standalone_release
    ~codex_home:daemon.Driver.codex_home (current_managed_bin daemon)

(* update_policy::ensure_allowed via the driver reader *)
let ensure_allowed daemon =
  Driver.ensure_updates_allowed daemon

(* release_selection_unstable *)
let release_selection_unstable daemon trigger =
  if
    is_stable daemon
    || (match trigger with
       | Restore_production _ -> Driver.manual_update_supported daemon
       | _ -> false)
  then Ok false
  else if trigger <> Scheduled then
    Error "standalone install selection changed during the update"
  else Ok true

(* fetch_installer_script *)
let fetch_installer_script supply =
  match supply.http_get install_url with
  | Ok (Success body) -> Ok body
  | Ok (Unsuccessful status) ->
      Error
        (Printf.sprintf
           "standalone Codex updater request failed with status %d"
           status)
  | Error _ as error -> error

(* run_installer_script (unix): /bin/sh -s in its own process
   group, script on stdin, stdout null, stderr tail ring of
   2KiB; SIGTERM cancels the group (TERM, 2s, KILL, installer
   lock cleanup when the recorded owner is the shell). *)
let run_installer_script script ~mode ~package_root :
    (control, string) result =
  let latest_guard, current_guard, previous_release, defer =
    match mode with
    | `Update release -> ("1", "0", release, "0")
    | `Restore release -> ("0", "1", release, "0")
    | `Migration -> ("0", "0", "", "1")
  in
  let codex_home =
    Filename.dirname (Filename.dirname package_root)
  in
  let env =
    let base =
      Unix.environment ()
      |> Array.to_list
      |> List.filter (fun entry ->
             not
               (List.exists
                  (fun key ->
                    Pid_backend.starts_with (key ^ "=") entry)
                  [
                    "CODEX_HOME";
                    "CODEX_INSTALL_DEFER_SELECTION";
                    "CODEX_INSTALL_DAEMON_ONLY";
                    "CODEX_RELEASE";
                    "CODEX_NON_INTERACTIVE";
                    "CODEX_INSTALL_IF_LATEST";
                    "CODEX_INSTALL_IF_CURRENT";
                    "CODEX_UPDATE_FROM_RELEASE";
                  ]))
    in
    Array.of_list
      (base
      @ [
          "CODEX_HOME=" ^ codex_home;
          "CODEX_INSTALL_DEFER_SELECTION=" ^ defer;
          "CODEX_INSTALL_DAEMON_ONLY="
          ^ (if Filename.basename package_root = "app-server-daemon"
             then "1"
             else "0");
          "CODEX_RELEASE=latest";
          "CODEX_NON_INTERACTIVE=1";
          "CODEX_INSTALL_IF_LATEST=" ^ latest_guard;
          "CODEX_INSTALL_IF_CURRENT=" ^ current_guard;
          "CODEX_UPDATE_FROM_RELEASE=" ^ previous_release;
        ])
  in
  let stdin_read, stdin_write = Unix.pipe () in
  let stderr_read, stderr_write = Unix.pipe () in
  let devnull =
    Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0
  in
  match Unix.fork () with
  | 0 ->
      (* child: new process group, exec /bin/sh -s *)
      (try ignore (Unix.setsid ()) with _ -> ());
      Unix.dup2 stdin_read Unix.stdin;
      Unix.dup2 devnull Unix.stdout;
      Unix.dup2 stderr_write Unix.stderr;
      List.iter Unix.close
        [ stdin_read; stdin_write; stderr_read; stderr_write; devnull ];
      (try
         Unix.execve "/bin/sh" [| "/bin/sh"; "-s" |] env
       with _ -> ());
      exit 127
  | pid ->
      List.iter Unix.close [ stdin_read; stderr_write; devnull ];
      (* feed the script, draining stderr tail concurrently *)
      Unix.set_nonblock stdin_write;
      Unix.set_nonblock stderr_read;
      let tail = Buffer.create installer_stderr_tail_bytes in
      let append_tail chunk =
        Buffer.add_string tail chunk;
        let length = Buffer.length tail in
        if length > installer_stderr_tail_bytes then begin
          let kept =
            Buffer.sub tail
              (length - installer_stderr_tail_bytes)
              installer_stderr_tail_bytes
          in
          Buffer.clear tail;
          Buffer.add_string tail kept
        end
      in
      let drain_stderr () =
        let chunk = Bytes.create 4096 in
        let rec loop () =
          match Unix.read stderr_read chunk 0 4096 with
          | 0 -> ()
          | read ->
              append_tail (Bytes.sub_string chunk 0 read);
              loop ()
          | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
          | exception Unix.Unix_error _ -> ()
        in
        loop ()
      in
      let cancel () =
        (try Unix.kill (-pid) Sys.sigterm with _ -> ());
        Unix.sleepf 2.0;
        (try Unix.kill (-pid) Sys.sigkill with _ -> ());
        let lock = Filename.concat package_root "install.lock.d" in
        let owner =
          try
            let ic = open_in_bin (Filename.concat lock "pid") in
            let text = really_input_string ic (in_channel_length ic) in
            close_in ic;
            String.trim text
          with _ -> ""
        in
        if owner = string_of_int pid then begin
          (try
             Array.iter
               (fun entry ->
                 try Unix.unlink (Filename.concat lock entry)
                 with _ -> ())
               (Sys.readdir lock)
           with _ -> ());
          (try Unix.rmdir lock with _ -> ())
        end;
        ignore (Unix.waitpid [] pid)
      in
      let rec feed offset =
        if !terminated then `Cancelled
        else if offset >= String.length script then `Fed
        else
          match
            Unix.select [ stderr_read ] [ stdin_write ] [] 0.25
          with
          | readable, writable, _ ->
              if readable <> [] then drain_stderr ();
              if writable = [] then feed offset
              else
                let chunk =
                  min 65536 (String.length script - offset)
                in
                (match
                   Unix.write_substring stdin_write script offset
                     chunk
                 with
                | written -> feed (offset + written)
                | exception Unix.Unix_error (Unix.EAGAIN, _, _) ->
                    feed offset
                | exception Unix.Unix_error (err, _, _) ->
                    `Write_error (Unix.error_message err))
          | exception Unix.Unix_error (Unix.EINTR, _, _) -> feed offset
      in
      (match feed 0 with
      | `Cancelled ->
          Unix.close stdin_write;
          cancel ();
          Unix.close stderr_read;
          Ok Stop
      | `Write_error message ->
          Unix.close stdin_write;
          cancel ();
          Unix.close stderr_read;
          Error
            ("failed to pass standalone Codex updater to shell: "
            ^ message)
      | `Fed ->
          Unix.close stdin_write;
          let rec wait () =
            if !terminated then begin
              cancel ();
              Ok Stop
            end
            else
              match Unix.waitpid [ Unix.WNOHANG ] pid with
              | 0, _ ->
                  drain_stderr ();
                  Unix.sleepf 0.05;
                  wait ()
              | _, Unix.WEXITED 0 ->
                  Unix.close stderr_read;
                  Ok Continue
              | _, status ->
                  (* 1s stderr drain before reporting *)
                  let deadline = Unix.gettimeofday () +. 1.0 in
                  while Unix.gettimeofday () < deadline do
                    drain_stderr ();
                    Unix.sleepf 0.05
                  done;
                  drain_stderr ();
                  Unix.close stderr_read;
                  let detail = String.trim (Buffer.contents tail) in
                  let status_text =
                    match status with
                    | Unix.WEXITED code ->
                        Printf.sprintf "exit status: %d" code
                    | Unix.WSIGNALED signal ->
                        Printf.sprintf "signal: %d" signal
                    | Unix.WSTOPPED signal ->
                        Printf.sprintf "stopped: %d" signal
                  in
                  if detail = "" then
                    Error
                      (Printf.sprintf
                         "standalone Codex updater exited with \
                          status %s"
                         status_text)
                  else
                    Error
                      (Printf.sprintf
                         "standalone Codex updater exited with \
                          status %s:\n%s"
                         status_text detail)
              | exception Unix.Unix_error (Unix.EINTR, _, _) -> wait ()
          in
          wait ())

(* update_once: policy/settings/selection gates twice (before
   fetch and before run), installer guard substrings, then
   restart-if-running with Busy retries.  Returns control and
   the restart outcome when one was reached. *)
let update_once supply daemon ~running_updater_identity ~trigger :
    (control * Driver.restart_outcome option, string) result =
  let auto_update_disabled () =
    match Driver.load_settings ~codex_home:daemon.Driver.codex_home with
    | Ok settings -> not settings.Pid_backend.auto_update_enabled
    | Error _ -> false
  in
  let gates () =
    match ensure_allowed daemon with
    | Error _ as error -> error
    | Ok () ->
        if trigger = Scheduled && auto_update_disabled () then
          Ok `Stop
        else
          match release_selection_unstable daemon trigger with
          | Error _ as error -> error
          | Ok true -> Ok `Unstable
          | Ok false -> Ok `Proceed
  in
  match gates () with
  | Error _ as error -> error
  | Ok `Stop -> Ok (Stop, None)
  | Ok `Unstable -> Ok (Continue, None)
  | Ok `Proceed -> (
      match Driver.selected_release daemon with
      | Error _ as error -> error
      | Ok (package_root, _release_dir, previous_release) -> (
          let mode_result =
            match trigger with
            | Restore_production expected ->
                if previous_release <> expected then
                  Error "daemon selection changed; retry the update"
                else Ok (`Restore previous_release, "CODEX_INSTALL_IF_CURRENT")
            | _ -> Ok (`Update previous_release, "CODEX_INSTALL_IF_LATEST")
          in
          match mode_result with
          | Error _ as error -> error
          | Ok (mode, guard) -> (
              let started = Unix.gettimeofday () in
              let script_result =
                Pid_backend.diagnostic_result "installer_fetch" started
                  (if !terminated then Ok None
                   else
                     Result.map Option.some
                       (fetch_installer_script supply))
              in
              match script_result with
              | Error _ as error -> error
              | Ok None -> Ok (Stop, None)
              | Ok (Some script) ->
                  if not (contains_substring script guard) then
                    Error
                      (Printf.sprintf
                         "standalone installer does not support %s \
                          guarded updates"
                         guard)
                  else if
                    Filename.basename package_root
                    = "app-server-daemon"
                    && not
                         (contains_substring script
                            "CODEX_INSTALL_DAEMON_ONLY")
                  then
                    Error
                      "installer does not support daemon-owned \
                       packages"
                  else
                    match gates () with
                    | Error _ as error -> error
                    | Ok `Stop -> Ok (Stop, None)
                    | Ok `Unstable -> Ok (Continue, None)
                    | Ok `Proceed ->
                        if
                          Pid_backend.package_root
                            ~codex_home:daemon.Driver.codex_home
                          <> package_root
                        then
                          Error
                            "daemon package root changed during \
                             the update; retry the command"
                        else
                          let started = Unix.gettimeofday () in
                          match
                            Pid_backend.diagnostic_result
                              "installer_run" started
                              (run_installer_script script ~mode
                                 ~package_root)
                          with
                          | Error _ as error -> error
                          | Ok Stop -> Ok (Stop, None)
                          | Ok Continue -> (
                              if
                                trigger <> Scheduled
                                && not (is_stable daemon)
                              then
                                Error
                                  "installer did not select a \
                                   stable latest release; retry \
                                   the update"
                              else
                                match
                                  release_selection_unstable daemon
                                    trigger
                                with
                                | Error _ as error -> error
                                | Ok true -> Ok (Continue, None)
                                | Ok false -> (
                                    match
                                      Pid_backend
                                      .resolved_managed_codex_bin
                                        (current_managed_bin daemon)
                                    with
                                    | Error _ as error -> error
                                    | Ok managed_codex_bin ->
                                        Pid_backend.diagnostic_event
                                          "package_selected"
                                          (J.Object
                                             [
                                               ( "release",
                                                 match
                                                   Driver
                                                   .selected_release
                                                     daemon
                                                 with
                                                 | Ok (_, _, name) ->
                                                     J.String name
                                                 | Error _ -> J.Null );
                                               ( "trigger",
                                                 J.String
                                                   (if
                                                      trigger
                                                      = Scheduled
                                                    then "scheduled"
                                                    else "manual") );
                                             ]);
                                        let restart_mode_result =
                                          match trigger with
                                          | Manual
                                          | Restore_production _ ->
                                              Ok
                                                Driver
                                                .If_binary_or_version_changed
                                          | Scheduled -> (
                                              match
                                                Pid_backend
                                                .executable_identity_result
                                                  managed_codex_bin
                                              with
                                              | Error _ as error ->
                                                  error
                                              | Ok identity ->
                                                  Ok
                                                    (if
                                                       identity
                                                       <> running_updater_identity
                                                     then
                                                       Driver
                                                       .If_binary_or_version_changed
                                                     else
                                                       Driver
                                                       .If_version_changed))
                                        in
                                        match restart_mode_result with
                                        | Error _ as error -> error
                                        | Ok restart_mode ->
                                            let rec restart_loop () =
                                              if !terminated then
                                                Ok (Stop, None)
                                              else
                                                match
                                                  Driver
                                                  .try_restart_if_running
                                                    daemon
                                                    ~mode:restart_mode
                                                    ~managed_codex_bin
                                                    ~package_root
                                                with
                                                | Error _ as error ->
                                                    error
                                                | Ok Driver.Busy ->
                                                    Unix.sleepf
                                                      restart_retry_interval;
                                                    restart_loop ()
                                                | Ok Driver.Restarted ->
                                                    Ok
                                                      ( Continue,
                                                        Some
                                                          Driver
                                                          .Restarted )
                                                | Ok Driver.Not_running ->
                                                    Ok
                                                      ( Continue,
                                                        Some
                                                          Driver
                                                          .Not_running )
                                                | Ok
                                                    Driver
                                                    .Already_current
                                                  when
                                                    restart_mode
                                                    = Driver
                                                      .If_binary_or_version_changed
                                                  ->
                                                    if
                                                      is_stable daemon
                                                      && Pid_backend
                                                         .resolved_managed_codex_bin
                                                           (current_managed_bin
                                                              daemon)
                                                         = Ok
                                                             managed_codex_bin
                                                    then
                                                      Ok
                                                        ( Continue,
                                                          Some
                                                            Driver
                                                            .Already_current )
                                                    else
                                                      Error
                                                        "managed \
                                                         daemon \
                                                         changed \
                                                         during the \
                                                         update; retry"
                                                | Ok Driver.Not_ready
                                                  when
                                                    trigger = Scheduled
                                                    && restart_mode
                                                       = Driver
                                                         .If_binary_or_version_changed
                                                  ->
                                                    Ok
                                                      ( Continue,
                                                        Some
                                                          Driver
                                                          .Not_ready )
                                                | Ok
                                                    ( Driver.Not_ready
                                                    | Driver
                                                      .Already_current )
                                                  ->
                                                    if
                                                      trigger
                                                      <> Scheduled
                                                    then
                                                      Error
                                                        "managed \
                                                         daemon could \
                                                         not restart; \
                                                         retry when it \
                                                         is ready"
                                                    else
                                                      Ok
                                                        ( (if
                                                             is_stable
                                                               daemon
                                                           then Continue
                                                           else Stop),
                                                          None )
                                            in
                                            restart_loop ())))))

(* manual_update::run: unsupported gate, previous identity,
   update_once, updated/message derivation.  Returns the
   UpdateOutput JSON fields or an error string; Interrupted
   is reported as the Stop disposition by the caller. *)
let manual_run supply daemon ~trigger =
  match Driver.load_settings ~codex_home:daemon.Driver.codex_home with
  | Error _ as error -> error
  | Ok settings ->
      let managed_running =
        match Driver.running_backend daemon settings with
        | Ok backend -> backend <> None
        | Error _ -> false
      in
      if
        (not
           (is_stable daemon
           || (match trigger with
              | Restore_production _ ->
                  Driver.manual_update_supported daemon
              | _ -> false)))
        || ((not managed_running)
            && Result.is_ok
                 (Driver.probe ~cli_version:daemon.Driver.cli_version
                    daemon.Driver.socket))
      then Ok (`Unsupported (Driver.update_unsupported daemon))
      else
        let managed_path = current_managed_bin daemon in
        match Driver.selected_release daemon with
        | Error _ as error -> error
        | Ok (_, previous_release_dir, _) -> (
            match
              Pid_backend.executable_identity_result managed_path
            with
            | Error _ as error -> error
            | Ok previous_identity -> (
                match
                  update_once supply daemon
                    ~running_updater_identity:previous_identity
                    ~trigger
                with
                | Error _ as error -> error
                | Ok (Stop, _) -> Ok `Interrupted
                | Ok (Continue, restart) -> (
                    let current_path = current_managed_bin daemon in
                    match
                      Pid_backend.managed_codex_version current_path
                    with
                    | Error _ as error -> error
                    | Ok installed_version -> (
                        match Driver.selected_release daemon with
                        | Error _ as error -> error
                        | Ok (_, release_dir, _) -> (
                            match
                              Pid_backend.executable_identity_result
                                current_path
                            with
                            | Error _ as error -> error
                            | Ok identity ->
                                let updated =
                                  previous_release_dir <> release_dir
                                  || not
                                       (Pid_backend
                                        .identity_same_contents
                                          previous_identity identity)
                                in
                                let running_version =
                                  match
                                    Driver.probe
                                      ~cli_version:
                                        daemon.Driver.cli_version
                                      daemon.Driver.socket
                                  with
                                  | Ok version -> Some version
                                  | Error _ -> None
                                in
                                let message =
                                  match restart with
                                  | Some Driver.Restarted ->
                                      "The managed installation \
                                       is ready and the running \
                                       daemon was restarted. \
                                       Active or queued work may \
                                       have been interrupted."
                                  | Some Driver.Already_current ->
                                      "The managed installation \
                                       and running daemon are \
                                       already current; the \
                                       daemon was left running."
                                  | Some Driver.Not_running ->
                                      "The managed installation \
                                       is ready; no daemon was \
                                       running when the updater \
                                       checked."
                                  | _ ->
                                      "successful manual update \
                                       has a restart outcome"
                                in
                                Ok
                                  (`Output
                                     (J.Object
                                        [
                                          ( "status",
                                            J.String
                                              (if updated then
                                                 "updated"
                                               else "noUpdate") );
                                          ( "managedCodexPath",
                                            J.String current_path );
                                          ( "installedVersion",
                                            J.String
                                              installed_version );
                                          ( "runningVersion",
                                            match running_version with
                                            | Some version ->
                                                J.String version
                                            | None -> J.Null );
                                          ( "message",
                                            J.String message );
                                        ])))))))

type disposition = Check | Continue | Unchanged | Stop

(* manual_update::handle_request: 7-byte frame within 5s;
   check? advances the first scheduled check, update runs a
   manual/restore update and answers Result<UpdateOutput,
   String> JSON. *)
let handle_request supply daemon fd restore_release =
  let request = Bytes.create 7 in
  let rec read_exact offset =
    if offset >= 7 then true
    else
      match Unix.select [ fd ] [] [] 5.0 with
      | [], _, _ -> false
      | _ -> (
          match Unix.read fd request offset (7 - offset) with
          | 0 -> false
          | read -> read_exact (offset + read)
          | exception Unix.Unix_error _ -> false)
      | exception Unix.Unix_error _ -> false
  in
  if not (read_exact 0) then Unchanged
  else
    let frame = Bytes.to_string request in
    if frame = "check?\n" then Check
    else if frame <> "update\n" then Unchanged
    else
      let trigger =
        match !restore_release with
        | Some release ->
            restore_release := None;
            Restore_production release
        | None -> Manual
      in
      let result = manual_run supply daemon ~trigger in
      let interrupted = result = Ok `Interrupted in
      let unsupported =
        match result with Ok (`Unsupported _) -> true | _ -> false
      in
      (* handle_request answers Result<UpdateOutput, String>
         JSON: {"Ok":<output>} or {"Err":"<message>"} *)
      let payload =
        match result with
        | Ok (`Output json) ->
            J.to_string (J.Object [ ("Ok", json) ])
        | Ok (`Unsupported outcome) -> (
            match J.parse (String.trim outcome.Driver.stdout) with
            | Ok json -> J.to_string (J.Object [ ("Ok", json) ])
            | Error _ -> String.trim outcome.Driver.stdout)
        | Ok `Interrupted ->
            J.to_string
              (J.Object [ ("Err", J.String "Interrupted") ])
        | Error message ->
            J.to_string (J.Object [ ("Err", J.String message) ])
      in
      (try Driver.write_all fd payload with _ -> ());
      if interrupted then Stop
      else if unsupported then Unchanged
      else Continue

(* adopt_managed_updater (unix): identity equal continues,
   unsupported managed bin stops, otherwise re-exec the
   managed updater in the state dir. *)
let adopt_managed_updater daemon ~running_identity :
    (control, string) result =
  match
    Pid_backend.resolved_managed_codex_bin (current_managed_bin daemon)
  with
  | Error _ as error -> error
  | Ok managed_bin -> (
      match Pid_backend.executable_identity_result managed_bin with
      | Error _ as error -> error
      | Ok identity ->
          if identity = running_identity then Ok Continue
          else if
            not (Pid_backend.supports_daemon_update_loop managed_bin)
          then Ok Stop
          else
            let state_dir =
              Pid_backend.state_dir
                ~codex_home:daemon.Driver.codex_home
            in
            (try Unix.chdir state_dir with _ -> ());
            (try
               Unix.execv managed_bin
                 [|
                   managed_bin;
                   "app-server";
                   "daemon";
                   "pid-update-loop";
                 |]
             with Unix.Unix_error (err, _, _) ->
               Error
                 (Printf.sprintf
                    "failed to replace updater with managed Codex \
                     binary %s: %s"
                    managed_bin (Unix.error_message err))))

let next_update_delay daemon =
  match Driver.load_settings ~codex_home:daemon.Driver.codex_home with
  | Ok settings when not settings.Pid_backend.auto_update_enabled ->
      None
  | Ok settings ->
      Some
        (float_of_int
           (max 60 (settings.Pid_backend.update_interval_minutes * 60)))
  | Error _ -> Some 60.0

(* run_with_http *)
let run_worker supply daemon ~restore_release =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Sys.set_signal Sys.sigterm
    (Sys.Signal_handle (fun _ -> terminated := true));
  (* update_loop::run order: current updater identity first
     (hashing the running executable), then legacy identity
     promotion for both backends (inspection failures ignored),
     and only then the manual-update socket bind -- a visible
     socket therefore means the worker is ready to answer
     frames, not still hashing. *)
  let running_identity =
    match
      Pid_backend.executable_identity_result Sys.executable_name
    with
    | Ok identity -> identity
    | Error _ ->
        { Pid_backend.digest = ""; path_digest = None }
  in
  List.iter
    (fun backend ->
      ignore (Pid_backend.promote_legacy_identity backend))
    [
      Driver.backend_paths daemon Pid_backend.default_settings;
      Driver.updater_backend daemon Pid_backend.default_settings;
    ];
  let socket_path =
    Pid_backend.manual_update_socket_path
      ~codex_home:daemon.Driver.codex_home
  in
  Pid_backend.mkdir_p (Filename.dirname socket_path);
  let listener, guard_drop =
    Codex_transport.bind_private_daemon_socket socket_path
  in
  let finish result =
    (try Unix.close listener with _ -> ());
    guard_drop ();
    result
  in
  let needs_managed_handoff =
    match
      Pid_backend.resolved_managed_codex_bin
        (current_managed_bin daemon)
    with
    | Ok managed_bin -> (
        match Pid_backend.executable_identity_result managed_bin with
        | Ok identity -> identity <> running_identity
        | Error _ -> true)
    | Error _ -> true
  in
  let auto_update_enabled =
    match Driver.load_settings ~codex_home:daemon.Driver.codex_home with
    | Ok settings -> settings.Pid_backend.auto_update_enabled
    | Error _ -> true
  in
  let restore_release = ref restore_release in
  let initial_delay =
    ref
      (!restore_release = None && not needs_managed_handoff
      && auto_update_enabled)
  in
  let next_check =
    ref
      (Unix.gettimeofday ()
      +. if !initial_delay then initial_update_delay else 15.0)
  in
  let manual_handoff_pending = ref needs_managed_handoff in
  let rec loop () =
    if !terminated then finish (Ok ())
    else
      let timeout =
        max 0.0 (min 0.25 (!next_check -. Unix.gettimeofday ()))
      in
      match Unix.select [ listener ] [] [] timeout with
      | [ _ ], _, _ -> (
          match Unix.accept listener with
          | fd, _ ->
              let disposition =
                try
                  handle_request supply daemon fd restore_release
                with _ -> Unchanged
              in
              (try Unix.close fd with _ -> ());
              (match disposition with
              | Check ->
                  if !initial_delay then
                    next_check := Unix.gettimeofday ();
                  loop ()
              | Stop -> finish (Ok ())
              | Continue | Unchanged ->
                  let auto_disabled =
                    match
                      Driver.load_settings
                        ~codex_home:daemon.Driver.codex_home
                    with
                    | Ok settings ->
                        not settings.Pid_backend.auto_update_enabled
                    | Error _ -> false
                  in
                  if auto_disabled then begin
                    (* drain queued requests before exiting *)
                    next_check := Unix.gettimeofday () +. 0.1;
                    loop ()
                  end
                  else if disposition = Unchanged then loop ()
                  else begin
                    initial_delay := false;
                    manual_handoff_pending := true;
                    next_check := Unix.gettimeofday ();
                    loop ()
                  end)
          | exception Unix.Unix_error _ -> loop ())
      | _ ->
          if Unix.gettimeofday () < !next_check then loop ()
          else scheduled ()
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  and scheduled () =
    (* authorizing CLI may have exited before its request *)
    if !restore_release <> None then finish (Ok ())
    else begin
      initial_delay := false;
      match Driver.update_policy_allowed daemon with
      | Ok false -> finish (Ok ())
      | Error _ ->
          prerr_endline
            "warning: daemon update policy is unavailable; retrying";
          next_check := Unix.gettimeofday () +. 60.0;
          loop ()
      | Ok true -> (
          match
            Driver.load_settings ~codex_home:daemon.Driver.codex_home
          with
          | Ok settings
            when not settings.Pid_backend.auto_update_enabled ->
              finish (Ok ())
          | Error _ ->
              next_check := Unix.gettimeofday () +. 60.0;
              loop ()
          | Ok _ ->
              if !manual_handoff_pending then
                if not (is_stable daemon) then
                  if
                    not
                      (Pid_backend.has_latest_selection_marker
                         ~codex_home:daemon.Driver.codex_home)
                  then finish (Ok ())
                  else begin
                    next_check := Unix.gettimeofday () +. 30.0;
                    loop ()
                  end
                else
                  match
                    adopt_managed_updater daemon
                      ~running_identity
                  with
                  | Ok Stop -> finish (Ok ())
                  | Ok Continue ->
                      manual_handoff_pending := false;
                      (match next_update_delay daemon with
                      | None -> finish (Ok ())
                      | Some delay ->
                          next_check := Unix.gettimeofday () +. delay;
                          loop ())
                  | Error message ->
                      prerr_endline
                        (Printf.sprintf
                           "warning: failed to refresh managed \
                            updater: %s"
                           message);
                      next_check := Unix.gettimeofday () +. 30.0;
                      loop ()
              else
                let started = Unix.gettimeofday () in
                match
                  update_once supply daemon
                    ~running_updater_identity:running_identity
                    ~trigger:Scheduled
                with
                | Ok (Stop, _) -> finish (Ok ())
                | Ok (Continue, Some _) ->
                    manual_handoff_pending := true;
                    next_check := Unix.gettimeofday ();
                    loop ()
                | Ok (Continue, None) -> (
                    match next_update_delay daemon with
                    | None -> finish (Ok ())
                    | Some delay ->
                        next_check := Unix.gettimeofday () +. delay;
                        loop ())
                | Error message ->
                    ignore
                      (Pid_backend.diagnostic_result
                         "scheduled_update" started
                         (Error message
                          : (unit, string) result));
                    (match next_update_delay daemon with
                    | None -> finish (Ok ())
                    | Some delay ->
                        next_check := Unix.gettimeofday () +. delay;
                        loop ()))
    end
  in
  loop ()

(* Root entry: `app-server daemon pid-update-loop
   [--restore-release R]`.  Stderr log routing
   (daemon-updater.stderr.log) is the pid backend spawn
   side; the worker writes warnings to stderr as upstream. *)
let run_pid_update_loop ~codex_home ~cli_version ~restore_release
    supply : Driver.outcome =
  let daemon = Driver.make_daemon ~codex_home ~cli_version in
  match
    (try run_worker supply daemon ~restore_release
     with
     | Failure message -> Error message
     | Unix.Unix_error (err, fn, arg) ->
         Error
           (Printf.sprintf "%s: %s %s" fn (Unix.error_message err)
              arg))
  with
  | Ok () -> { Driver.stdout = ""; stderr = ""; exit_code = 0 }
  | Error message -> Driver.error_outcome message
