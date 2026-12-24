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
   - Paths (fix round 5, pid backend): socket $CODEX_HOME/
     app-server-control/app-server-control.sock; state dir
     $CODEX_HOME/app-server-daemon (settings.json, daemon.lock,
     daemon.pid / daemon-updater.pid JSON pid records);
     package root packages/app-server-daemon (dedicated) or
     packages/standalone (legacy), managed bin current/bin/codex
     (packaged) or current/codex (legacy).

   Scope note: fix round 5 landed the pid backend, control
   client, settings merge/validation, operation lock,
   start/restart/stop/version/bootstrap/update/remote-control
   flows, updater eligibility, try-restart-if-running, release
   pruning and manual-update request in-partition.  Residuals:
   update download/install loop + pid-update-loop worker
   dispatch (root), executable-identity/blake3, managed
   update policy source.  Root
   dispatch still routes only start/restart/stop/version
   (entry 598).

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

module Pid_backend = Codex_appserver_daemon_pid_backend
module Control_client = Codex_appserver_daemon_control_client

(* upstream package-root selection (dedicated vs legacy
   standalone) and pid-record location live in the pid backend *)
let managed_codex_path = Pid_backend.managed_codex_bin
let pid_file_path = Pid_backend.pid_file

let probe = Control_client.probe
let write_all = Control_client.write_all
let control_rpc = Control_client.control_rpc
let remote_control_rpc = Control_client.remote_control_rpc
let request_shutdown = Control_client.request_shutdown

type settings = Pid_backend.settings

let load_settings = Pid_backend.load_settings
let load_settings_for_stop = Pid_backend.load_settings_for_stop
let save_settings = Pid_backend.save_settings

(* ---------- websocket client probe (client.rs) ---------- *)

(* ---------- daemon context ---------- *)

type daemon = {
  codex_home : string;
  cli_version : string;
  socket : string;
  managed_bin : string;
}

let make_daemon ~codex_home ~cli_version =
  {
    codex_home;
    cli_version;
    socket = socket_path ~codex_home;
    managed_bin = Pid_backend.managed_codex_bin ~codex_home;
  }

let backend_paths daemon settings =
  {
    Pid_backend.codex_bin = daemon.managed_bin;
    pid_file = Pid_backend.pid_file ~codex_home:daemon.codex_home;
    feature_overrides = settings.Pid_backend.feature_overrides;
    kind =
      Pid_backend.App_server
        { remote_control_enabled = settings.Pid_backend.remote_control_enabled };
  }

let updater_backend daemon _settings =
  {
    Pid_backend.codex_bin = daemon.managed_bin;
    pid_file =
      Pid_backend.update_pid_file ~codex_home:daemon.codex_home;
    feature_overrides = [];
    kind = Pid_backend.Update_loop { restore_release = None };
  }

let running_backend daemon settings =
  match
    Pid_backend.is_starting_or_running
      (backend_paths daemon settings)
  with
  | Ok true -> Ok (Some (backend_paths daemon settings))
  | Ok false -> Ok None
  | Error _ as error -> error

let ensure_managed_codex_bin daemon =
  if Pid_backend.is_file daemon.managed_bin then Ok ()
  else
    Error
      (Printf.sprintf
         "daemon executable not found at %s; run `codex \
          app-server daemon update --from-cli` from a complete \
          CLI package to repair and pin the daemon"
         daemon.managed_bin)

let managed_version_best_effort daemon =
  match Pid_backend.managed_codex_version daemon.managed_bin with
  | Ok version -> Some version
  | Error _ -> None

let output_json daemon ~status ~backend ~pid ~app_server_version =
  let output : Daemon.lifecycle_output =
    {
      status;
      backend;
      pid;
      managed_codex_path = daemon.managed_bin;
      managed_codex_version = managed_version_best_effort daemon;
      socket_path = daemon.socket;
      cli_version = Some daemon.cli_version;
      app_server_version;
    }
  in
  J.to_string (Daemon.lifecycle_output_json output) ^ "\n"

let error_outcome message =
  { stdout = ""; stderr = "Error: " ^ message ^ "\n"; exit_code = 1 }

let json_outcome fields =
  {
    stdout = J.to_string (J.Object fields) ^ "\n";
    stderr = "";
    exit_code = 0;
  }

let unmanaged_error =
  "app server is running but is not managed by codex app-server \
   daemon"

(* operation lock: daemon.lock flock, wait grace max + 75s *)
let acquire_operation_lock daemon =
  Pid_backend.acquire_lock_file
    (Pid_backend.operation_lock_file ~codex_home:daemon.codex_home)
    ~timeout_seconds:375.0
    ~timeout_message:
      (Printf.sprintf "timed out waiting for daemon operation lock %s"
         (Pid_backend.operation_lock_file
            ~codex_home:daemon.codex_home))

let with_operation_lock daemon f =
  match acquire_operation_lock daemon with
  | Error message -> error_outcome message
  | Ok lock_fd ->
      let outcome =
        try f () with exn -> error_outcome (Printexc.to_string exn)
      in
      Unix.close lock_fd;
      outcome

(* ---------- prepare_install (Missing mode) ---------- *)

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

let platform_target () =
  let machine =
    try
      let ic = Unix.open_process_args_in "uname" [| "uname"; "-m" |] in
      let line = try input_line ic with End_of_file -> "" in
      ignore (Unix.close_process_in ic);
      String.trim line
    with _ -> "x86_64"
  in
  machine ^ "-unknown-linux-gnu"

let rec copy_tree source destination =
  Pid_backend.mkdir_p destination;
  Array.iter
    (fun entry ->
      let from = Filename.concat source entry in
      let into = Filename.concat destination entry in
      match (Unix.lstat from).Unix.st_kind with
      | Unix.S_DIR -> copy_tree from into
      | Unix.S_LNK ->
          let target = Unix.readlink from in
          (try Unix.symlink target into with _ -> ())
      | Unix.S_REG ->
          let ic = open_in_bin from in
          let oc = open_out_bin into in
          let buffer = Bytes.create 65536 in
          let rec pump () =
            let read = input ic buffer 0 (Bytes.length buffer) in
            if read > 0 then begin
              output oc buffer 0 read;
              pump ()
            end
          in
          pump ();
          close_in ic;
          close_out oc;
          Unix.chmod into (Unix.stat from).Unix.st_perm
      | _ -> ())
    (Sys.readdir source)

let stable_version version =
  let components = String.split_on_char '.' version in
  List.length components = 3
  && List.for_all
       (fun component ->
         component <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') component)
       components

(* prepare (InstallMode::Missing): no-op when a selection or a
   running daemon already exists; otherwise install the local
   CLI package into packages/app-server-daemon/releases and
   select it as current. *)
let prepare_install daemon settings =
  let root =
    Filename.concat
      (Filename.concat daemon.codex_home "packages")
      "app-server-daemon"
  in
  let previous_root =
    Pid_backend.package_root ~codex_home:daemon.codex_home
  in
  let probe_ok =
    Result.is_ok (probe ~cli_version:daemon.cli_version daemon.socket)
  in
  let backend_running =
    match running_backend daemon settings with
    | Ok (Some _) -> true
    | _ -> false
  in
  if previous_root <> root || backend_running || probe_ok then
    Ok ()
  else if Pid_backend.present (Filename.concat root "current") then
    ensure_managed_codex_bin daemon
  else begin
    (* prepare_from_package: create_dir_all(root) runs before the
       backend/probe rechecks and the local-package source check,
       so a failed bootstrap/restart still leaves the dedicated
       packages/app-server-daemon directory behind. *)
    Pid_backend.mkdir_p root;
    match local_package_dir () with
    | None ->
        Error
          "this CLI has no complete local package; install a \
           packaged Codex CLI or use the standalone installer"
    | Some source -> (
        let manifest_path =
          Filename.concat source "codex-package.json"
        in
        let manifest =
          try
            let ic = open_in_bin manifest_path in
            let text =
              really_input_string ic (in_channel_length ic)
            in
            close_in ic;
            (match J.parse text with
            | Ok json -> Ok json
            | Error _ -> Error "invalid codex-package.json")
          with exn -> Error (Printexc.to_string exn)
        in
        match manifest with
        | Error message -> Error message
        | Ok manifest ->
            let version =
              Option.value (J.string_field "version" manifest)
                ~default:""
            in
            let target = platform_target () in
            let entrypoint = "bin/codex" in
            if
              J.string_field "target" manifest <> Some target
              || J.string_field "entrypoint" manifest
                 <> Some entrypoint
            then
              Error
                "the CLI package does not match this platform or \
                 executable"
            else begin
              prerr_endline
                (Printf.sprintf
                   "Installing daemon from CLI version %s into %s..."
                   version root);
              let releases = Filename.concat root "releases" in
              Pid_backend.mkdir_p releases;
              let name =
                if stable_version version then
                  version ^ "-" ^ target
                else "local-" ^ version ^ "-" ^ target
              in
              let release = Filename.concat releases name in
              if not (Sys.file_exists release) then begin
                let stage =
                  Filename.concat releases
                    (".staging." ^ string_of_int (Unix.getpid ()))
                in
                copy_tree source stage;
                if
                  not
                    (Pid_backend.present
                       (Filename.concat stage "codex"))
                then
                  (try
                     Unix.symlink "bin/codex"
                       (Filename.concat stage "codex")
                   with _ -> ());
                Unix.rename stage release
              end;
              (* select current -> releases/<name> *)
              let current = Filename.concat root "current" in
              (try Unix.unlink current with _ -> ());
              Unix.symlink
                (Filename.concat "releases" name)
                current;
              if stable_version version then begin
                let oc =
                  open_out_bin
                    (Filename.concat root "auto-update-version")
                in
                output_string oc name;
                close_out oc
              end;
              Ok ()
            end)
  end

(* ---------- updater eligibility (ensure_managed_updater) ---------- *)

(* update_policy.rs: managed requirements
   [features] daemon_updates, default true.  Sources in
   precedence order (loader/mod.rs): system
   /etc/codex/requirements.toml, then legacy
   /etc/codex/managed_config.toml reinterpreted as
   requirements; cloud bundle requirements are root supply.
   An invalid (non-bool) value is a load error, not a default. *)
let updates_allowed_of_text text =
  let in_features = ref false in
  let result = ref (Ok true) in
  List.iter
    (fun raw_line ->
      let line = String.trim raw_line in
      if String.length line > 0 && line.[0] = '[' then
        in_features := line = "[features]"
      else if !in_features then
        match String.index_opt line '=' with
        | Some eq
          when String.trim (String.sub line 0 eq) = "daemon_updates" ->
            let value =
              String.trim
                (String.sub line (eq + 1)
                   (String.length line - eq - 1))
            in
            (* strip a trailing comment outside quotes *)
            let value =
              match String.index_opt value '#' with
              | Some _hash when value = "true" || value = "false" ->
                  value
              | Some hash ->
                  String.trim (String.sub value 0 hash)
              | None -> value
            in
            result :=
              (match value with
              | "true" -> Ok true
              | "false" -> Ok false
              | other ->
                  Error
                    (Printf.sprintf
                       "failed to load managed daemon update \
                        policy: invalid type: %s, expected a \
                        boolean for `daemon_updates`"
                       other))
        | _ -> ())
    (String.split_on_char '\n' text);
  !result

let read_text_opt path =
  try
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some text
  with Sys_error _ | End_of_file -> None

let update_policy_allowed _daemon =
  match read_text_opt "/etc/codex/requirements.toml" with
  | Some text -> updates_allowed_of_text text
  | None -> (
      match read_text_opt "/etc/codex/managed_config.toml" with
      | Some text -> updates_allowed_of_text text
      | None -> Ok true)

let ensure_updates_allowed daemon =
  match update_policy_allowed daemon with
  | Ok true -> Ok ()
  | Ok false ->
      Error
        "Daemon updates are disabled by managed policy \
         (features.daemon_updates = false)."
  | Error _ as error -> error

let ensure_managed_updater daemon settings =
  let updater = updater_backend daemon settings in
  let stop_updater () =
    match Pid_backend.stop updater with
    | Ok () -> Ok false
    | Error _ as error -> error
  in
  match update_policy_allowed daemon with
  | Error _ as error -> error
  | Ok policy_allowed ->
      if (not settings.Pid_backend.auto_update_enabled) || not policy_allowed
      then stop_updater ()
      else if
        not
          (Pid_backend.is_stable_standalone_release
             ~codex_home:daemon.codex_home daemon.managed_bin)
      then
        if
          Pid_backend.has_latest_selection_marker
            ~codex_home:daemon.codex_home
        then Ok false
        else stop_updater ()
      else
        match
          Pid_backend.resolved_managed_codex_bin daemon.managed_bin
        with
        | Error _ ->
            if
              Pid_backend.has_latest_selection_marker
                ~codex_home:daemon.codex_home
            then Ok false
            else stop_updater ()
        | Ok codex_bin ->
            if
              not (Pid_backend.supports_daemon_update_loop codex_bin)
              || not
                   (Pid_backend.is_stable_standalone_release
                      ~codex_home:daemon.codex_home
                      daemon.managed_bin)
              || (match
                    Pid_backend.resolved_managed_codex_bin
                      daemon.managed_bin
                  with
                 | Ok selected -> selected <> codex_bin
                 | Error _ -> true)
            then
              if
                Pid_backend.has_latest_selection_marker
                  ~codex_home:daemon.codex_home
              then Ok false
              else stop_updater ()
            else
              let worker =
                { updater with Pid_backend.codex_bin = codex_bin }
              in
              match Pid_backend.start worker with
              | Ok _ -> Ok true
              | Error _ as error -> error

let is_bootstrapped daemon settings =
  let preconditions =
    settings.Pid_backend.auto_update_enabled
    && Result.value (update_policy_allowed daemon) ~default:false
    && Pid_backend.is_stable_standalone_release
         ~codex_home:daemon.codex_home daemon.managed_bin
    && Pid_backend.supports_daemon_update_loop daemon.managed_bin
  in
  if not preconditions then
    match running_backend daemon settings with
    | Ok backend -> Ok (backend <> None)
    | Error _ as error -> error
  else
    Pid_backend.is_starting_or_running
      (updater_backend daemon settings)

(* ---------- readiness (wait_until_ready) ---------- *)

let wait_until_ready daemon backend =
  let deadline = Unix.gettimeofday () +. 30.0 in
  let rec loop () =
    match probe ~cli_version:daemon.cli_version daemon.socket with
    | Ok version -> Ok version
    | Error _ ->
        let exited =
          match backend with
          | Some backend -> (
              match Pid_backend.running_record backend with
              | Ok None -> true
              | _ -> false)
          | None -> false
        in
        if exited || Unix.gettimeofday () >= deadline then
          let context =
            Printf.sprintf "app server did not become ready on %s"
              daemon.socket
          in
          let context =
            context
            ^ Printf.sprintf
                "\n\nDaemon used app-server:\n  path: %s\n  \
                 version: %s"
                daemon.managed_bin
                (Option.value (managed_version_best_effort daemon)
                   ~default:"unknown")
          in
          let context =
            match backend with
            | Some backend ->
                fst
                  (Pid_backend.append_stderr_log_tail_context
                     backend context)
            | None -> context
          in
          Error context
        else begin
          Unix.sleepf 0.05;
          loop ()
        end
  in
  loop ()

(* ---------- lifecycle flows (lib.rs) ---------- *)

(* thread_recovery::discard_pending: remove the loaded-threads
   snapshot under app-server-daemon/; NotFound is success *)
let discard_pending_recovery daemon =
  let path =
    Filename.concat
      (Filename.concat daemon.codex_home "app-server-daemon")
      "loaded-threads.json"
  in
  try
    Unix.unlink path;
    Ok ()
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
  | Unix.Unix_error (err, _, _) ->
      Error
        (Printf.sprintf "failed to clear daemon recovery file: %s"
           (Unix.error_message err))

let warn_discard_recovery daemon prefix =
  match discard_pending_recovery daemon with
  | Ok () -> ()
  | Error message -> prerr_endline (prefix ^ message)

let start_daemon daemon feature_overrides =
  match load_settings ~codex_home:daemon.codex_home with
  | Error message -> error_outcome message
  | Ok settings -> (
      let settings =
        if feature_overrides = [] then settings
        else { settings with Pid_backend.feature_overrides }
      in
      match probe ~cli_version:daemon.cli_version daemon.socket with
      | Ok version ->
          let backend =
            match running_backend daemon settings with
            | Ok (Some _) -> Some Daemon.Backend_pid
            | _ -> None
          in
          if backend <> None then
            ignore (ensure_managed_updater daemon settings);
          {
            stdout =
              output_json daemon
                ~status:Daemon.Status_already_running ~backend
                ~pid:None ~app_server_version:(Some version);
            stderr = "";
            exit_code = 0;
          }
      | Error _ -> (
          match running_backend daemon settings with
          | Ok (Some backend) -> (
              match wait_until_ready daemon (Some backend) with
              | Ok version ->
                  ignore (ensure_managed_updater daemon settings);
                  {
                    stdout =
                      output_json daemon
                        ~status:Daemon.Status_already_running
                        ~backend:(Some Daemon.Backend_pid) ~pid:None
                        ~app_server_version:(Some version);
                    stderr = "";
                    exit_code = 0;
                  }
              | Error message -> error_outcome message)
          | _ -> (
              warn_discard_recovery daemon
                "warning: failed to clear stale daemon recovery                  before start: ";
              match prepare_install daemon settings with
              | Error message -> error_outcome message
              | Ok () ->
                  let daemon =
                    {
                      daemon with
                      managed_bin =
                        Pid_backend.managed_codex_bin
                          ~codex_home:daemon.codex_home;
                    }
                  in
                  match ensure_managed_codex_bin daemon with
                  | Error message -> error_outcome message
                  | Ok () ->
                      let save_result =
                        if feature_overrides = [] then Ok ()
                        else
                          save_settings
                            ~codex_home:daemon.codex_home settings
                      in
                      (match save_result with
                      | Error message -> error_outcome message
                      | Ok () -> (
                          let backend =
                            backend_paths daemon settings
                          in
                          match Pid_backend.start backend with
                          | Error message -> error_outcome message
                          | Ok pid -> (
                              match
                                wait_until_ready daemon
                                  (Some backend)
                              with
                              | Error message ->
                                  error_outcome message
                              | Ok version ->
                                  (match
                                     ensure_managed_updater daemon
                                       settings
                                   with
                                  | Ok _ -> ()
                                  | Error message ->
                                      prerr_endline
                                        (Printf.sprintf
                                           "warning: failed to \
                                            ensure managed updater \
                                            after app-server start: \
                                            %s"
                                           message));
                                  {
                                    stdout =
                                      output_json daemon
                                        ~status:Daemon.Status_started
                                        ~backend:
                                          (Some Daemon.Backend_pid)
                                        ~pid
                                        ~app_server_version:
                                          (Some version);
                                    stderr = "";
                                    exit_code = 0;
                                  }))))))

let restart_with_settings daemon settings =
  let probe_ok =
    Result.is_ok (probe ~cli_version:daemon.cli_version daemon.socket)
  in
  match running_backend daemon settings with
  | Ok None when probe_ok -> error_outcome unmanaged_error
  | _ -> (
      match prepare_install daemon settings with
      | Error message -> error_outcome message
      | Ok () ->
          let daemon =
            {
              daemon with
              managed_bin =
                Pid_backend.managed_codex_bin
                  ~codex_home:daemon.codex_home;
            }
          in
          if not settings.Pid_backend.auto_update_enabled then
            ignore
              (Pid_backend.stop (updater_backend daemon settings));
          match ensure_managed_codex_bin daemon with
          | Error message -> error_outcome message
          | Ok () -> (
              let stop_result =
                match running_backend daemon settings with
                | Ok (Some backend) ->
                    warn_discard_recovery daemon
                      "warning: failed to clear stale daemon                        recovery before restart: ";
                    Pid_backend.stop_with_grace backend
                      ~grace_seconds:
                        settings.Pid_backend.shutdown_grace_seconds
                | _ -> Ok ()
              in
              match stop_result with
              | Error message -> error_outcome message
              | Ok () -> (
                  let save_result =
                    match load_settings ~codex_home:daemon.codex_home with
                    | Ok current when current = settings -> Ok ()
                    | _ ->
                        save_settings ~codex_home:daemon.codex_home
                          settings
                  in
                  match save_result with
                  | Error message -> error_outcome message
                  | Ok () -> (
                      let backend = backend_paths daemon settings in
                      match Pid_backend.start backend with
                      | Error message -> error_outcome message
                      | Ok pid -> (
                          match
                            wait_until_ready daemon (Some backend)
                          with
                          | Error message -> error_outcome message
                          | Ok version ->
                              (match
                                 ensure_managed_updater daemon
                                   settings
                               with
                              | Ok _ -> ()
                              | Error message ->
                                  prerr_endline
                                    (Printf.sprintf
                                       "warning: failed to ensure \
                                        managed updater after \
                                        app-server restart: %s"
                                       message));
                              {
                                stdout =
                                  output_json daemon
                                    ~status:Daemon.Status_restarted
                                    ~backend:(Some Daemon.Backend_pid)
                                    ~pid
                                    ~app_server_version:(Some version);
                                stderr = "";
                                exit_code = 0;
                              })))))

(* features/src/legacy.rs ALIASES: legacy key -> canonical
   feature key (feature_for_key) *)
let canonical_feature_key name =
  match name with
  | "connectors" -> "apps"
  | "enable_experimental_windows_sandbox" ->
      "experimental_windows_sandbox"
  | "experimental_use_unified_exec_tool" -> "unified_exec"
  | "request_permissions" -> "exec_permission_approvals"
  | "web_search" -> "web_search_request"
  | "imagegenext" -> "image_generation"
  | "collab" -> "multi_agent"
  | "memory_tool" -> "memories"
  | "telepathy" -> "chronicle"
  | "codex_hooks" -> "hooks"
  | other -> other

(* launch.rs feature merge: caller overrides over saved;
   restart replaces saved aliases of the same canonical key
   (retain saved whose canonical key the caller did not set) *)
let merge_feature_overrides saved caller =
  let merged =
    List.filter
      (fun (name, _) ->
        not (List.mem_assoc (canonical_feature_key name) caller))
      saved
    @ caller
  in
  List.sort (fun (a, _) (b, _) -> String.compare a b) merged

let restart_daemon daemon feature_overrides =
  match load_settings ~codex_home:daemon.codex_home with
  | Error message -> error_outcome message
  | Ok settings ->
      let settings =
        {
          settings with
          Pid_backend.feature_overrides =
            merge_feature_overrides settings.Pid_backend.feature_overrides
              feature_overrides;
        }
      in
      restart_with_settings daemon settings

let stop_daemon daemon =
  let settings =
    load_settings_for_stop ~codex_home:daemon.codex_home
  in
  let outcome =
  match running_backend daemon settings with
  | Ok (Some backend) -> (
      match
        Pid_backend.stop_with_grace backend
          ~grace_seconds:settings.Pid_backend.shutdown_grace_seconds
      with
      | Error message -> error_outcome message
      | Ok () ->
          {
            stdout =
              output_json daemon ~status:Daemon.Status_stopped
                ~backend:(Some Daemon.Backend_pid) ~pid:None
                ~app_server_version:None;
            stderr = "";
            exit_code = 0;
          })
  | _ ->
      if
        Result.is_ok
          (probe ~cli_version:daemon.cli_version daemon.socket)
      then error_outcome unmanaged_error
      else
        {
          stdout =
            output_json daemon ~status:Daemon.Status_not_running
              ~backend:None ~pid:None ~app_server_version:None;
          stderr = "";
          exit_code = 0;
        }
  in
  if outcome.exit_code = 0 then
    warn_discard_recovery daemon
      "warning: failed to clear saved threads after daemon stop: ";
  outcome

let version_daemon daemon =
  match load_settings ~codex_home:daemon.codex_home with
  | Error message -> error_outcome message
  | Ok settings -> (
      match probe ~cli_version:daemon.cli_version daemon.socket with
      | Ok version ->
          let backend =
            match running_backend daemon settings with
            | Ok (Some _) -> Some Daemon.Backend_pid
            | _ -> None
          in
          {
            stdout =
              output_json daemon ~status:Daemon.Status_running
                ~backend ~pid:None
                ~app_server_version:(Some version);
            stderr = "";
            exit_code = 0;
          }
      | Error (Control_client.Connect_failed cause) ->
          error_outcome
            (Printf.sprintf
               "failed to connect to %s\n\nCaused by:\n    %s"
               daemon.socket cause)
      | Error (Control_client.Probe_failed message) -> error_outcome message)

(* ---------- bootstrap / remote control ---------- *)

let bootstrap_locked daemon ~remote_control_enabled =
  match load_settings ~codex_home:daemon.codex_home with
  | Error message -> error_outcome message
  | Ok loaded ->
      let settings = { loaded with remote_control_enabled } in
      let probe_ok =
        Result.is_ok
          (probe ~cli_version:daemon.cli_version daemon.socket)
      in
      (match running_backend daemon settings with
      | Ok None when probe_ok -> error_outcome unmanaged_error
      | _ -> (
          match prepare_install daemon settings with
          | Error message -> error_outcome message
          | Ok () ->
              let daemon =
                {
                  daemon with
                  managed_bin =
                    Pid_backend.managed_codex_bin
                      ~codex_home:daemon.codex_home;
                }
              in
              (match ensure_managed_codex_bin daemon with
              | Error message -> error_outcome message
              | Ok () -> (
                  match
                    save_settings ~codex_home:daemon.codex_home
                      settings
                  with
                  | Error message -> error_outcome message
                  | Ok () -> (
                      ignore
                        (Pid_backend.stop
                           (updater_backend daemon settings));
                      (* stale manual-update rendezvous socket *)
                      let manual_socket =
                        Pid_backend.manual_update_socket_path
                          ~codex_home:daemon.codex_home
                      in
                      (match Unix.lstat manual_socket with
                      | stats
                        when stats.Unix.st_kind = Unix.S_SOCK
                             || stats.Unix.st_kind = Unix.S_LNK ->
                          (try Unix.unlink manual_socket with _ -> ())
                      | _ -> ()
                      | exception Unix.Unix_error _ -> ());
                      let stop_result =
                        match running_backend daemon settings with
                        | Ok (Some backend) ->
                            warn_discard_recovery daemon
                              "warning: failed to clear stale                                daemon recovery before bootstrap: ";
                            Pid_backend.stop_with_grace backend
                              ~grace_seconds:
                                settings.Pid_backend.shutdown_grace_seconds
                        | _ -> Ok ()
                      in
                      match stop_result with
                      | Error message -> error_outcome message
                      | Ok () -> (
                          let backend =
                            backend_paths daemon settings
                          in
                          match Pid_backend.start backend with
                          | Error message -> error_outcome message
                          | Ok _pid -> (
                              match
                                wait_until_ready daemon
                                  (Some backend)
                              with
                              | Error message ->
                                  error_outcome message
                              | Ok version -> (
                                  match
                                    ensure_managed_updater daemon
                                      settings
                                  with
                                  | Error message ->
                                      error_outcome message
                                  | Ok auto_update_enabled ->
                                      (* manual socket wait *)
                                      let wait_result =
                                        if
                                          auto_update_enabled
                                          && Pid_backend
                                             .supports_daemon_command
                                               daemon.managed_bin
                                               [ "update"; "--help" ]
                                        then
                                          let updater =
                                            updater_backend daemon
                                              settings
                                          in
                                          let deadline =
                                            Unix.gettimeofday ()
                                            +. 30.0
                                          in
                                          let rec wait () =
                                            let running =
                                              match
                                                Pid_backend
                                                .is_starting_or_running
                                                  updater
                                              with
                                              | Ok value -> value
                                              | Error _ -> false
                                            in
                                            let socket_present =
                                              try
                                                (Unix.stat
                                                   manual_socket)
                                                  .Unix.st_kind
                                                = Unix.S_SOCK
                                              with _ -> false
                                            in
                                            if
                                              running
                                              && socket_present
                                            then Ok ()
                                            else if
                                              (not running)
                                              || Unix.gettimeofday ()
                                                 >= deadline
                                            then
                                              let reason =
                                                if running then
                                                  "timed out"
                                                else "exited"
                                              in
                                              let context =
                                                Printf.sprintf
                                                  "daemon updater %s \
                                                   before becoming \
                                                   ready on %s"
                                                  reason
                                                  manual_socket
                                              in
                                              Error
                                                (fst
                                                   (Pid_backend
                                                    .append_stderr_log_tail_context
                                                      updater context))
                                            else begin
                                              Unix.sleepf 0.05;
                                              wait ()
                                            end
                                          in
                                          wait ()
                                        else Ok ()
                                      in
                                      match wait_result with
                                      | Error message ->
                                          error_outcome message
                                      | Ok () ->
                                          json_outcome
                                            [
                                              ( "status",
                                                J.String
                                                  "bootstrapped" );
                                              ( "backend",
                                                J.String "pid" );
                                              ( "autoUpdateEnabled",
                                                J.Bool
                                                  auto_update_enabled
                                              );
                                              ( "remoteControlEnabled",
                                                J.Bool
                                                  settings
                                                    .remote_control_enabled
                                              );
                                              ( "managedCodexPath",
                                                J.String
                                                  daemon.managed_bin
                                              );
                                              ( "managedCodexVersion",
                                                match
                                                  managed_version_best_effort
                                                    daemon
                                                with
                                                | Some version ->
                                                    J.String version
                                                | None -> J.Null );
                                              ( "socketPath",
                                                J.String daemon.socket
                                              );
                                              ( "cliVersion",
                                                J.String
                                                  daemon.cli_version );
                                              ( "appServerVersion",
                                                J.String version );
                                            ]))))))))

let set_remote_control_locked daemon enable =
  match load_settings ~codex_home:daemon.codex_home with
  | Error message -> error_outcome message
  | Ok previous -> (
      let backend =
        match running_backend daemon previous with
        | Ok backend -> backend
        | Error _ -> None
      in
      if
        backend = None
        && Result.is_ok
             (probe ~cli_version:daemon.cli_version daemon.socket)
      then error_outcome unmanaged_error
      else if previous.Pid_backend.remote_control_enabled = enable then
        (* already: wait ready + RPC the live daemon *)
        let version_result =
          match backend with
          | Some backend -> wait_until_ready daemon (Some backend)
          | None -> Ok ""
        in
        (match version_result with
        | Error message -> error_outcome message
        | Ok version -> (
            let rpc_result =
              if backend = None then Ok J.Null
              else
                remote_control_rpc ~cli_version:daemon.cli_version
                  daemon.socket enable
            in
            match rpc_result with
            | Error message -> error_outcome message
            | Ok _ ->
                json_outcome
                  ([
                     ( "status",
                       J.String
                         (if enable then "alreadyEnabled"
                          else "alreadyDisabled") );
                   ]
                  @ (if backend <> None then
                       [ ("backend", J.String "pid") ]
                     else [])
                  @ [
                      ("remoteControlEnabled", J.Bool enable);
                      ("socketPath", J.String daemon.socket);
                      ("cliVersion", J.String daemon.cli_version);
                    ]
                  @
                  if backend <> None then
                    [ ("appServerVersion", J.String version) ]
                  else [])))
      else
        (* change: ensure bin, save, restart the managed daemon *)
        let ensure_result =
          if backend <> None then ensure_managed_codex_bin daemon
          else Ok ()
        in
        match ensure_result with
        | Error message -> error_outcome message
        | Ok () -> (
            let settings =
              { previous with Pid_backend.remote_control_enabled = enable }
            in
            match
              save_settings ~codex_home:daemon.codex_home settings
            with
            | Error message -> error_outcome message
            | Ok () -> (
                match backend with
                | None ->
                    json_outcome
                      [
                        ( "status",
                          J.String
                            (if enable then "enabled"
                             else "disabled") );
                        ("remoteControlEnabled", J.Bool enable);
                        ("socketPath", J.String daemon.socket);
                        ("cliVersion", J.String daemon.cli_version);
                      ]
                | Some running -> (
                    warn_discard_recovery daemon
                      "warning: failed to clear stale recovery                        before remote-control restart: ";
                    match
                      Pid_backend.stop_with_grace running
                        ~grace_seconds:
                          settings.Pid_backend.shutdown_grace_seconds
                    with
                    | Error message -> error_outcome message
                    | Ok () -> (
                        let backend =
                          backend_paths daemon settings
                        in
                        match Pid_backend.start backend with
                        | Error message -> error_outcome message
                        | Ok _ -> (
                            match
                              wait_until_ready daemon (Some backend)
                            with
                            | Error message -> error_outcome message
                            | Ok version ->
                                (match
                                   ensure_managed_updater daemon
                                     settings
                                 with
                                | Ok _ -> ()
                                | Error message ->
                                    prerr_endline
                                      (Printf.sprintf
                                         "warning: failed to ensure \
                                          managed updater after \
                                          remote-control change: %s"
                                         message));
                                json_outcome
                                  [
                                    ( "status",
                                      J.String
                                        (if enable then "enabled"
                                         else "disabled") );
                                    ("backend", J.String "pid");
                                    ( "remoteControlEnabled",
                                      J.Bool enable );
                                    ( "socketPath",
                                      J.String daemon.socket );
                                    ( "cliVersion",
                                      J.String daemon.cli_version );
                                    ( "appServerVersion",
                                      J.String version );
                                  ]))))))

(* ---------- manual update (manual_update.rs request) ---------- *)

let update_unsupported daemon =
  let running_version =
    match probe ~cli_version:daemon.cli_version daemon.socket with
    | Ok version -> Some version
    | Error _ -> None
  in
  json_outcome
    [
      ("status", J.String "unsupported");
      ("managedCodexPath", J.String daemon.managed_bin);
      ( "installedVersion",
        match managed_version_best_effort daemon with
        | Some version -> J.String version
        | None -> J.Null );
      ( "runningVersion",
        match running_version with
        | Some version -> J.String version
        | None -> J.Null );
      ( "message",
        J.String
          "This command requires a daemon package selected from \
           its managed releases directory." );
    ]

(* update_loop::selected_release: (package_root, canonical
   current release dir, release name) *)
let selected_release daemon =
  let root = Pid_backend.package_root ~codex_home:daemon.codex_home in
  match
    (try Some (Unix.realpath (Filename.concat root "current"))
     with _ -> None)
  with
  | Some release -> Ok (root, release, Filename.basename release)
  | None ->
      Error
        (Printf.sprintf "failed to resolve %s"
           (Filename.concat root "current"))

(* manual_update::is_managed_release *)
let is_managed_release daemon =
  match selected_release daemon with
  | Error _ -> false
  | Ok (root, release, _) ->
      let bin =
        Pid_backend.managed_codex_bin ~codex_home:daemon.codex_home
      in
      (match
         (try
            Some (Unix.realpath (Filename.concat root "releases"))
          with _ -> None)
       with
      | Some releases -> Filename.dirname release = releases
      | None -> false)
      && Pid_backend.is_file bin
      &&
      match (try Some (Unix.realpath bin) with _ -> None) with
      | Some canonical ->
          Pid_backend.starts_with (release ^ "/") canonical
      | None -> false

let manual_update_supported daemon =
  Pid_backend.is_stable_standalone_release
    ~codex_home:daemon.codex_home
    (Pid_backend.managed_codex_bin ~codex_home:daemon.codex_home)
  || is_managed_release daemon

(* manual_update::request (fix round 14): no policy gate on
   the requesting side -- ensure_allowed runs in the worker's
   update_once and surfaces as the Err string response.  A
   one-shot updater may exit after accepting but before
   answering: empty responses retry against a successor for
   30s, then fall back to the normal startup path when no
   worker owns the pid.  An Unsupported answer from a
   scheduled/older updater that cannot restore a pin is
   replaced under the operation lock when the selection is
   not stable. *)
let manual_update_request daemon =
  let socket =
    Pid_backend.manual_update_socket_path
      ~codex_home:daemon.codex_home
  in
  let connect () =
    let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    match Codex_transport.connect_unix fd socket with
    | Ok () -> Some fd
    | Error _ ->
        Unix.close fd;
        None
  in
  let exchange fd =
    (try write_all fd "update\n" with _ -> ());
    let buffer = Buffer.create 4096 in
    let chunk = Bytes.create 4096 in
    let rec read_all () =
      if Buffer.length buffer >= 16 * 1024 then ()
      else
        match Unix.read fd chunk 0 (Bytes.length chunk) with
        | 0 -> ()
        | read ->
            Buffer.add_subbytes buffer chunk 0 read;
            read_all ()
        | exception Unix.Unix_error _ -> ()
    in
    read_all ();
    Unix.close fd;
    Buffer.contents buffer
  in
  (* Result<UpdateOutput, String> wire: {"Ok":<output>} or
     {"Err":"<message>"} (manual_update::handle_request) *)
  let status_of_response response =
    match J.parse response with
    | Ok json -> (
        match J.find "Ok" json with
        | Some output -> J.string_field "status" output
        | None -> None)
    | Error _ -> None
  in
  let outcome_of_response response =
    match J.parse response with
    | Ok json -> (
        match (J.find "Ok" json, J.find "Err" json) with
        | Some output, _ ->
            {
              stdout = J.to_string output ^ "\n";
              stderr = "";
              exit_code = 0;
            }
        | None, Some (J.String message) -> error_outcome message
        | _ -> error_outcome "invalid response from daemon updater")
    | Error _ -> error_outcome "invalid response from daemon updater"
  in
  let updater_running settings =
    match
      Pid_backend.is_starting_or_running
        (updater_backend daemon settings)
    with
    | Ok running -> running
    | Error _ -> false
  in
  (* startup path under the operation lock; returns the
     connected fd or a terminal outcome *)
  let start_worker_and_connect () =
    match acquire_operation_lock daemon with
    | Error message -> Error (error_outcome message)
    | Ok lock_fd ->
        let finish result =
          Unix.close lock_fd;
          result
        in
        (match connect () with
        | Some fd -> finish (Ok fd)
        | None -> (
            match load_settings ~codex_home:daemon.codex_home with
            | Error message -> finish (Error (error_outcome message))
            | Ok settings ->
                (* supported check short-circuits before the
                   running-backend probe, whose pid reservation
                   probe would leave daemon.pid.lock *)
                if not (manual_update_supported daemon) then
                  finish (Error (update_unsupported daemon))
                else if
                  (match running_backend daemon settings with
                   | Ok backend -> backend = None
                   | Error _ -> false)
                  && Result.is_ok
                       (probe ~cli_version:daemon.cli_version
                          daemon.socket)
                then finish (Error (update_unsupported daemon))
                else
                  (* stop any stale worker, launch a one-shot
                     from the current executable; restore
                     authority only when pinned *)
                  let stop_result =
                    Pid_backend.stop (updater_backend daemon settings)
                  in
                  match stop_result with
                  | Error message ->
                      finish (Error (error_outcome message))
                  | Ok () -> (
                      let restore_release =
                        if
                          Pid_backend.is_stable_standalone_release
                            ~codex_home:daemon.codex_home
                            (Pid_backend.managed_codex_bin
                               ~codex_home:daemon.codex_home)
                        then Ok None
                        else
                          Result.map
                            (fun (_, _, name) -> Some name)
                            (selected_release daemon)
                      in
                      match restore_release with
                      | Error message ->
                          finish (Error (error_outcome message))
                      | Ok restore_release -> (
                          let worker =
                            {
                              Pid_backend.codex_bin =
                                Sys.executable_name;
                              pid_file =
                                Pid_backend.update_pid_file
                                  ~codex_home:daemon.codex_home;
                              feature_overrides = [];
                              kind =
                                Pid_backend.Update_loop
                                  { restore_release };
                            }
                          in
                          match Pid_backend.start worker with
                          | Error message ->
                              finish
                                (Error (error_outcome message))
                          | Ok _ ->
                              let deadline =
                                Unix.gettimeofday () +. 30.0
                              in
                              let rec wait () =
                                match connect () with
                                | Some fd -> finish (Ok fd)
                                | None ->
                                    if
                                      Unix.gettimeofday ()
                                      >= deadline
                                    then
                                      finish
                                        (Error
                                           (error_outcome
                                              "timed out waiting \
                                               for the daemon \
                                               updater to accept a \
                                               manual request"))
                                    else begin
                                      Unix.sleepf 0.05;
                                      wait ()
                                    end
                              in
                              wait ()))))
  in
  let rec request replacement_deadline =
    let connection =
      match replacement_deadline with
      | Some deadline -> (
          let rec wait_successor () =
            match connect () with
            | Some fd -> Ok fd
            | None ->
                if Unix.gettimeofday () +. 29.0 >= deadline then
                  match
                    load_settings ~codex_home:daemon.codex_home
                  with
                  | Ok settings when not (updater_running settings)
                    ->
                      (* no successor owns the pid: normal
                         startup path *)
                      start_worker_and_connect ()
                  | _ ->
                      if Unix.gettimeofday () >= deadline then
                        Error
                          (error_outcome
                             "timed out waiting for the \
                              replacement daemon updater")
                      else begin
                        Unix.sleepf 0.05;
                        wait_successor ()
                      end
                else if Unix.gettimeofday () >= deadline then
                  Error
                    (error_outcome
                       "timed out waiting for the replacement \
                        daemon updater")
                else begin
                  Unix.sleepf 0.05;
                  wait_successor ()
                end
          in
          wait_successor ())
      | None -> (
          match connect () with
          | Some fd -> Ok fd
          | None -> start_worker_and_connect ())
    in
    match connection with
    | Error outcome -> outcome
    | Ok fd ->
        let response = exchange fd in
        if response = "" then
          let deadline =
            match replacement_deadline with
            | Some deadline -> deadline
            | None -> Unix.gettimeofday () +. 30.0
          in
          if Unix.gettimeofday () >= deadline then
            error_outcome
              "daemon updater disconnected before responding"
          else begin
            Unix.sleepf 0.05;
            request (Some deadline)
          end
        else if
          status_of_response response = Some "unsupported"
          && manual_update_supported daemon
        then
          (* scheduled/older updater cannot restore a pin:
             replace it under the lock when not stable *)
          match acquire_operation_lock daemon with
          | Error message -> error_outcome message
          | Ok lock_fd ->
              let replace =
                (not
                   (Pid_backend.is_stable_standalone_release
                      ~codex_home:daemon.codex_home
                      (Pid_backend.managed_codex_bin
                         ~codex_home:daemon.codex_home)))
                &&
                match load_settings ~codex_home:daemon.codex_home with
                | Ok settings ->
                    ignore
                      (Pid_backend.stop
                         (updater_backend daemon settings));
                    true
                | Error _ -> false
              in
              Unix.close lock_fd;
              if replace then request None
              else outcome_of_response response
        else outcome_of_response response
  in
  request None

(* ---------- try_restart_if_running + pruning gate ---------- *)

type restart_mode =
  | Always
  | If_version_changed
  | If_binary_or_version_changed

type restart_outcome =
  | Busy
  | Not_ready
  | Already_current
  | Restarted
  | Not_running

(* lib.rs restart_decision: IfBinaryOrVersionChanged is
   resolved before this point (unreachable); Always restarts
   even when the probe fails (forced refresh), only
   IfVersionChanged with no probe is NotReady. *)
let restart_decision mode probe_version managed_version =
  match (mode, probe_version, managed_version) with
  | If_binary_or_version_changed, _, _ ->
      invalid_arg
        "binary comparison is resolved before restart decision"
  | If_version_changed, None, _ -> `Not_ready
  | If_version_changed, Some running, Some managed
    when running = managed ->
      `Already_current
  | _ -> `Restart

(* release_pruning::prune, gated by the caller on root suffix
   + install lock + selection recheck *)
let prune_releases daemon settings =
  let root =
    Filename.concat
      (Filename.concat daemon.codex_home "packages")
      "app-server-daemon"
  in
  let releases = Filename.concat root "releases" in
  let current = Filename.concat root "current" in
  let selected =
    try Unix.realpath current with _ -> ""
  in
  let history =
    try
      let ic = open_in_bin (Filename.concat root "selection-history") in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    with _ -> ""
  in
  let history_lines = String.split_on_char '\n' history in
  let previous =
    match history_lines with _ :: previous :: _ -> previous | _ -> ""
  in
  let identity =
    try
      let stats = Unix.lstat current in
      Printf.sprintf "%d %d %d.000000000" stats.Unix.st_dev
        stats.Unix.st_ino (int_of_float stats.Unix.st_ctime)
    with _ -> ""
  in
  let expected_history =
    Printf.sprintf "%s\n%s\n%s\n" (Filename.basename selected)
      previous identity
  in
  if
    selected = "" || history <> expected_history
    || Filename.dirname selected
       <> (try Unix.realpath releases with _ -> releases)
  then Error "invalid or stale daemon selection"
  else
    let server = backend_paths daemon settings in
    let updater = updater_backend daemon settings in
    let worker_running backend =
      match Pid_backend.is_starting_or_running backend with
      | Ok value -> value
      | Error _ -> false
    in
    if
      (not (worker_running server))
      && Result.is_ok
           (probe ~cli_version:daemon.cli_version daemon.socket)
    then Error "unmanaged daemon"
    else if worker_running server || worker_running updater then
      (* running executable identity unknown in-partition *)
      Error "unknown running package"
    else begin
      let caller =
        try Unix.realpath Sys.executable_name with _ -> ""
      in
      Array.iter
        (fun entry ->
          let path = Filename.concat releases entry in
          if
            path <> selected && entry <> previous
            && not (Pid_backend.starts_with (path ^ "/") caller)
          then
            let manifest =
              try
                let ic =
                  open_in_bin
                    (Filename.concat path "codex-package.json")
                in
                let text =
                  really_input_string ic (in_channel_length ic)
                in
                close_in ic;
                match J.parse text with
                | Ok json -> Some json
                | Error _ -> None
              with _ -> None
            in
            match manifest with
            | Some manifest ->
                let version =
                  Option.value (J.string_field "version" manifest)
                    ~default:""
                in
                let target =
                  Option.value (J.string_field "target" manifest)
                    ~default:""
                in
                let entrypoint =
                  Option.value
                    (J.string_field "entrypoint" manifest)
                    ~default:""
                in
                let managed_name =
                  entry = version ^ "-" ^ target
                  || (Pid_backend.starts_with "local-" entry
                     && Pid_backend.ends_with ("-" ^ target) entry)
                in
                if
                  managed_name
                  && (entrypoint = "bin/codex"
                     || entrypoint = "bin/codex.exe")
                  && Pid_backend.is_file
                       (Filename.concat path entrypoint)
                then begin
                  let retired =
                    Filename.concat releases
                      (".retired."
                      ^ string_of_int (Unix.getpid ()))
                  in
                  Pid_backend.mkdir_p retired;
                  Unix.rename path
                    (Filename.concat retired "release");
                  let rec remove_tree target_path =
                    match (Unix.lstat target_path).Unix.st_kind with
                    | Unix.S_DIR ->
                        Array.iter
                          (fun child ->
                            remove_tree
                              (Filename.concat target_path child))
                          (Sys.readdir target_path);
                        Unix.rmdir target_path
                    | _ -> Unix.unlink target_path
                  in
                  remove_tree retired
                end
            | None -> ())
        (try Sys.readdir releases with _ -> [||]);
      Ok ()
    end

let try_restart_if_running daemon ~mode ~managed_codex_bin
    ~package_root =
  (* try-lock only: Busy when another lifecycle op holds it *)
  let lock_path =
    Pid_backend.operation_lock_file ~codex_home:daemon.codex_home
  in
  Pid_backend.mkdir_p (Filename.dirname lock_path);
  let lock_fd =
    Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_WRONLY ] 0o644
  in
  if not (Pid_backend.try_lock lock_fd) then begin
    Unix.close lock_fd;
    Ok Busy
  end
  else
    let finish result =
      Unix.close lock_fd;
      result
    in
    match load_settings ~codex_home:daemon.codex_home with
    | Error message -> finish (Error message)
    | Ok settings -> (
        (* current_managed_codex_bin recomputed per check: an
           installer can move a legacy binary into bin/ while
           the updater waits (lib.rs) *)
        let selection_current () =
          let current =
            Pid_backend.managed_codex_bin
              ~codex_home:daemon.codex_home
          in
          Pid_backend.is_stable_standalone_release
            ~codex_home:daemon.codex_home current
          &&
          match Pid_backend.resolved_managed_codex_bin current with
          | Ok resolved -> resolved = managed_codex_bin
          | Error _ -> false
        in
        (* common tail (lib.rs): selection recheck, then the
           pruning gate under install lock; Busy/NotReady and
           superseded-selection exits precede cleanup *)
        let finish_with_pruning outcome =
          if not (selection_current ()) then
            finish (Ok Already_current)
          else begin
            if
              Filename.basename package_root = "app-server-daemon"
            then begin
              let install_lock_path =
                Filename.concat package_root ".install.lock"
              in
              match
                Pid_backend.acquire_lock_file install_lock_path
                  ~timeout_seconds:10.0
                  ~timeout_message:"install lock timeout"
              with
              | Ok install_fd ->
                  if selection_current () then
                    ignore (prune_releases daemon settings);
                  Unix.close install_fd
              | Error _ -> ()
            end;
            finish (Ok outcome)
          end
        in
        match running_backend daemon settings with
        | Ok (Some backend) ->
            let probe_version =
              match
                probe ~cli_version:daemon.cli_version daemon.socket
              with
              | Ok version -> Some version
              | Error _ -> None
            in
            (* lib.rs order: probe, managed version (error
               propagates), selection recheck, identity
               resolution (errors propagate) *)
            let managed_version_result =
              match probe_version with
              | Some _ ->
                  Result.map Option.some
                    (Pid_backend.managed_codex_version
                       managed_codex_bin)
              | None -> Ok None
            in
            (match managed_version_result with
            | Error message -> finish (Error message)
            | Ok managed_version ->
            if not (selection_current ()) then
              finish (Ok Already_current)
            else (
              (* IfBinaryOrVersionChanged: identity equal to the
                 running record downgrades to IfVersionChanged,
                 otherwise Always (lib.rs try_restart_if_running) *)
              let mode_result =
                match mode with
                | If_binary_or_version_changed -> (
                    match
                      Pid_backend.executable_identity_result
                        managed_codex_bin
                    with
                    | Error _ as error -> error
                    | Ok managed -> (
                        match
                          Pid_backend.running_executable_identity
                            backend
                        with
                        | Error _ as error -> error
                        | Ok running ->
                            Ok
                              (if running = Some managed then
                                 If_version_changed
                               else Always)))
                | other -> Ok other
              in
              match mode_result with
              | Error message -> finish (Error message)
              | Ok mode ->
              (match
                 restart_decision mode probe_version managed_version
               with
              | `Not_ready ->
                  Pid_backend.diagnostic_event "daemon_not_ready"
                    (J.Object []);
                  finish (Ok Not_ready)
              | `Already_current ->
                  finish_with_pruning Already_current
              | `Restart -> (
                  warn_discard_recovery daemon
                    "warning: failed to clear stale daemon                      recovery before update: ";
                  Pid_backend.diagnostic_event "restart_requested"
                    (J.Object
                       [
                         ( "shutdownGraceSeconds",
                           J.int settings.Pid_backend.shutdown_grace_seconds );
                       ]);
                  let started = Unix.gettimeofday () in
                  let shutdown =
                    Pid_backend.diagnostic_result "shutdown" started
                      (Pid_backend.stop_with_grace backend
                         ~grace_seconds:
                           settings.Pid_backend.shutdown_grace_seconds)
                  in
                  match shutdown with
                  | Error message -> finish (Error message)
                  | Ok () -> (
                      let replacement =
                        {
                          (backend_paths daemon settings) with
                          Pid_backend.codex_bin = managed_codex_bin;
                        }
                      in
                      let started = Unix.gettimeofday () in
                      let launch =
                        Pid_backend.diagnostic_result
                          "replacement_launch" started
                          (Pid_backend.start replacement)
                      in
                      match launch with
                      | Error message -> finish (Error message)
                      | Ok _ -> (
                          let started = Unix.gettimeofday () in
                          let readiness =
                            Pid_backend.diagnostic_result "readiness"
                              started
                              (wait_until_ready daemon
                                 (Some replacement))
                          in
                          match readiness with
                          | Error message -> finish (Error message)
                          | Ok _ -> finish_with_pruning Restarted))))))
        | Ok None ->
            if
              Result.is_ok
                (probe ~cli_version:daemon.cli_version daemon.socket)
            then finish (Error unmanaged_error)
            else begin
              Pid_backend.diagnostic_event "daemon_not_running"
                (J.Object []);
              finish_with_pruning Not_running
            end
        | Error message -> finish (Error message))

(* ---------- entry points ---------- *)

let run_command_with_features ~codex_home ~cli_version
    ~feature_overrides command : outcome =
  let daemon = make_daemon ~codex_home ~cli_version in
  match command with
  | Version -> version_daemon daemon
  | Update -> manual_update_request daemon
  | Start ->
      with_operation_lock daemon (fun () ->
          start_daemon daemon feature_overrides)
  | Restart ->
      with_operation_lock daemon (fun () ->
          restart_daemon daemon feature_overrides)
  | Stop -> with_operation_lock daemon (fun () -> stop_daemon daemon)
  | Bootstrap ->
      with_operation_lock daemon (fun () ->
          bootstrap_locked daemon ~remote_control_enabled:false)
  | Enable_remote_control ->
      with_operation_lock daemon (fun () ->
          set_remote_control_locked daemon true)
  | Disable_remote_control ->
      with_operation_lock daemon (fun () ->
          set_remote_control_locked daemon false)

let run_command ~codex_home ~cli_version command : outcome =
  run_command_with_features ~codex_home ~cli_version
    ~feature_overrides:[] command

(* launch.rs start_with_features / restart_with_features *)
let start_with_features ~codex_home ~cli_version features =
  let daemon = make_daemon ~codex_home ~cli_version in
  with_operation_lock daemon (fun () ->
      match load_settings ~codex_home with
      | Error message -> error_outcome message
      | Ok settings ->
          let overrides =
            merge_feature_overrides settings.Pid_backend.feature_overrides
              features
          in
          start_daemon daemon overrides)

let restart_with_features ~codex_home ~cli_version features =
  let daemon = make_daemon ~codex_home ~cli_version in
  with_operation_lock daemon (fun () ->
      match load_settings ~codex_home with
      | Error message -> error_outcome message
      | Ok settings -> (
          match running_backend daemon settings with
          | Ok None ->
              error_outcome
                "no running managed daemon; rerun the command to \
                 check the current server"
          | _ ->
              let overrides =
                merge_feature_overrides settings.Pid_backend.feature_overrides
                  features
              in
              if overrides = settings.Pid_backend.feature_overrides then
                start_daemon daemon overrides
              else
                restart_with_settings daemon
                  { settings with Pid_backend.feature_overrides = overrides }))

(* ensure_remote_control_started branch (421): bootstrapped
   daemons enable + start with empty overrides, else
   bootstrap with remote control on *)
let ensure_remote_control_started ~codex_home ~cli_version =
  let daemon = make_daemon ~codex_home ~cli_version in
  with_operation_lock daemon (fun () ->
      match load_settings ~codex_home with
      | Error message -> error_outcome message
      | Ok settings -> (
          match is_bootstrapped daemon settings with
          | Ok true ->
              ignore (set_remote_control_locked daemon true);
              start_daemon daemon []
          | _ ->
              bootstrap_locked daemon ~remote_control_enabled:true))
