(* Cross-platform helper for preventing idle sleep while a turn
   is running, transcribed 1:1 from upstream
   utils/sleep-inhibitor/src/{lib,linux_inhibitor,macos,
   windows_inhibitor,iokit_bindings,dummy}.rs (baseline
   52baeae).

   Platform behavior:
   - macOS: native IOKit power assertions instead of spawning
     caffeinate.
   - Linux: spawns systemd-inhibit or gnome-session-inhibit
     while active.
   - Windows: PowerCreateRequest + PowerSetRequest with
     PowerRequestSystemRequired.
   - Other platforms: no-op backend.

   The Linux backend executes for real here (child process,
   PDEATHSIG armed in the child before exec via a python3
   prctl shim that execs the backend in place (same pid,
   PDEATHSIG survives exec); direct spawn only when no
   python3 is on PATH). The macOS/Windows decision
   logic is transcribed over OS-primitive records, following
   codex_platform_proxy: those primitives run only on their
   OSes, and Linux yields the Linux backend.

   Reuse: copy-style, no ocaml_opencode_lib link. *)

let assertion_reason = "Codex is running an active turn"

(* ---------- platform selection (lib.rs cfg arms) ---------- *)

type platform =
  | Linux
  | Macos
  | Windows
  | Other_platform

let platform_of_target_os = function
  | "linux" -> Linux
  | "macos" -> Macos
  | "windows" -> Windows
  | _ -> Other_platform

let platform_backend_module = function
  | Linux -> "linux_inhibitor"
  | Macos -> "macos"
  | Windows -> "windows_inhibitor"
  | Other_platform -> "dummy"

(* ---------- Linux backend (linux_inhibitor.rs) ---------- *)

let linux_app_id = "codex"

(* Keep the blocker process alive "long enough" without needing
   restarts: i32::MAX seconds, accepted by common sleep
   implementations. *)
let blocker_sleep_seconds = "2147483647"

type linux_backend =
  | Systemd_inhibit
  | Gnome_session_inhibit

let linux_backend_debug = function
  | Systemd_inhibit -> "SystemdInhibit"
  | Gnome_session_inhibit -> "GnomeSessionInhibit"

(* spawn_backend command plans, argv verbatim. *)
let linux_backend_program = function
  | Systemd_inhibit -> "systemd-inhibit"
  | Gnome_session_inhibit -> "gnome-session-inhibit"

let linux_backend_args = function
  | Systemd_inhibit ->
      [
        "--what=idle";
        "--mode=block";
        "--who";
        linux_app_id;
        "--why";
        assertion_reason;
        "--";
        "sleep";
        blocker_sleep_seconds;
      ]
  | Gnome_session_inhibit ->
      [
        "--inhibit";
        "idle";
        "--reason";
        assertion_reason;
        "sleep";
        blocker_sleep_seconds;
      ]

(* The pre_exec contract: PR_SET_PDEATHSIG = SIGTERM in the
   child, then raise SIGTERM if the parent already changed
   (fork/exec race where the parent exits before PDEATHSIG is
   armed). parent_pid is captured before spawn. *)
type parent_death_signal_plan = {
  plan_parent_pid : int;
  plan_signal_name : string;
  plan_raise_if_reparented : bool;
}

let parent_death_signal_plan parent_pid =
  {
    plan_parent_pid = parent_pid;
    plan_signal_name = "SIGTERM";
    plan_raise_if_reparented = true;
  }

let parent_death_signal_action plan current_parent_pid =
  if current_parent_pid <> plan.plan_parent_pid then
    Some plan.plan_signal_name
  else None

(* Backend attempt order: the preferred backend first when one
   previously succeeded, otherwise systemd then gnome. *)
let linux_backend_order preferred =
  match preferred with
  | Some Systemd_inhibit -> [ Systemd_inhibit; Gnome_session_inhibit ]
  | Some Gnome_session_inhibit -> [ Gnome_session_inhibit; Systemd_inhibit ]
  | None -> [ Systemd_inhibit; Gnome_session_inhibit ]

(* child_exited: kill/wait errors of kind InvalidInput mean the
   child already exited and are not warned about. *)
type io_error_kind =
  | Not_found
  | Invalid_input
  | Other_io_error of string

let child_exited kind = kind = Invalid_input

(* Warning wording, verbatim from linux_inhibitor.rs. *)
let linux_warnings =
  [
    "Linux sleep inhibitor backend exited unexpectedly; attempting fallback";
    "Failed to query Linux sleep inhibitor backend status; attempting restart";
    "Linux sleep inhibitor backend exited immediately";
    "Failed to query Linux sleep inhibitor backend status after spawn";
    "Failed to stop Linux sleep inhibitor backend after status probe failure";
    "Failed to reap Linux sleep inhibitor backend after status probe failure";
    "Failed to start Linux sleep inhibitor backend";
    "No Linux sleep inhibitor backend is available";
    "Failed to stop Linux sleep inhibitor backend";
    "Failed to reap Linux sleep inhibitor backend";
  ]

(* The acquire decision for an already-active backend: a live
   child makes acquire a no-op; an exited child or a status
   error falls through to a restart attempt over the ordered
   backends. *)
type active_child_status =
  | Child_running
  | Child_exited of string
  | Child_status_error of string

type acquire_decision =
  | Already_active
  | Restart_backends of linux_backend list

let acquire_decision_of preferred status =
  match status with
  | Some Child_running -> Already_active
  | Some (Child_exited _) | Some (Child_status_error _) | None ->
      Restart_backends (linux_backend_order preferred)

(* Per-backend spawn outcome handling inside acquire:
   - running child: become active, remember preference, clear
     the missing-backend log latch;
   - exited immediately: warn (once, via the latch) and try
     the next backend;
   - status probe error: warn, kill and reap the child
     (suppressing already-exited errors), try the next;
   - spawn error: warn unless NotFound, try the next.
   After all backends fail, warn once and set the latch. *)
type spawn_outcome =
  | Spawn_running
  | Spawn_exited_immediately of string
  | Spawn_status_error of string
  | Spawn_failed of io_error_kind

type spawn_step =
  | Become_active
  | Try_next_backend of { warn : bool; kill_and_reap : bool }

let spawn_step_of should_log_failures = function
  | Spawn_running -> Become_active
  | Spawn_exited_immediately _ ->
      Try_next_backend { warn = should_log_failures; kill_and_reap = false }
  | Spawn_status_error _ ->
      Try_next_backend { warn = should_log_failures; kill_and_reap = true }
  | Spawn_failed Not_found ->
      Try_next_backend { warn = false; kill_and_reap = false }
  | Spawn_failed _ ->
      Try_next_backend { warn = should_log_failures; kill_and_reap = false }

type linux_inhibit_state =
  | Inactive
  | Active of { backend : linux_backend; child_pid : int }

type linux_sleep_inhibitor = {
  mutable linux_state : linux_inhibit_state;
  mutable preferred_backend : linux_backend option;
  mutable missing_backend_logged : bool;
  mutable linux_warnings_emitted : string list;
}

let linux_sleep_inhibitor_new () =
  {
    linux_state = Inactive;
    preferred_backend = None;
    missing_backend_logged = false;
    linux_warnings_emitted = [];
  }

let linux_warn inhibitor message =
  inhibitor.linux_warnings_emitted <-
    inhibitor.linux_warnings_emitted @ [ message ]

(* Resolve [program] on PATH (execvp semantics for the
   NotFound arm: upstream spawn fails ENOENT before any
   child exists, and that failure is never warned about). *)
let program_on_path program =
  if String.contains program '/' then
    try
      Unix.access program [ Unix.X_OK ];
      true
    with Unix.Unix_error _ -> false
  else
    match Sys.getenv_opt "PATH" with
    | None -> false
    | Some path ->
        List.exists
          (fun dir ->
            let dir = if dir = "" then "." else dir in
            try
              Unix.access (dir ^ "/" ^ program) [ Unix.X_OK ];
              true
            with Unix.Unix_error _ -> false)
          (String.split_on_char ':' path)

(* pre_exec shim: prctl(PR_SET_PDEATHSIG=1, SIGTERM=15), then
   the fork/exec race check (parent already changed -> raise
   SIGTERM), then execvp the backend argv verbatim. The shim
   process becomes the backend, so pid/parentage match the
   upstream pre_exec spawn exactly. *)
let pdeathsig_shim =
  "import ctypes,os,signal,sys;"
  ^ "ctypes.CDLL(None,use_errno=True).prctl(1,15,0,0,0);"
  ^ "parent=int(sys.argv[1]);"
  ^ "os.kill(os.getpid(),signal.SIGTERM) if os.getppid()!=parent else None;"
  ^ "os.execvp(sys.argv[2],sys.argv[2:])"

let spawn_linux_backend backend =
  let program = linux_backend_program backend in
  if not (program_on_path program) then
    raise (Unix.Unix_error (Unix.ENOENT, "create_process", program));
  let argv = program :: linux_backend_args backend in
  let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0 in
  let pid =
    if program_on_path "python3" then
      Unix.create_process "python3"
        (Array.of_list
           ("python3" :: "-c" :: pdeathsig_shim
            :: string_of_int (Unix.getpid ())
            :: argv))
        devnull devnull devnull
    else
      Unix.create_process program (Array.of_list argv) devnull devnull
        devnull
  in
  Unix.close devnull;
  pid

let child_status_now pid =
  match Unix.waitpid [ Unix.WNOHANG ] pid with
  | 0, _ -> Child_running
  | _, Unix.WEXITED code -> Child_exited (Printf.sprintf "exit %d" code)
  | _, Unix.WSIGNALED signal ->
      Child_exited (Printf.sprintf "signal %d" signal)
  | _, Unix.WSTOPPED signal ->
      Child_exited (Printf.sprintf "stopped %d" signal)
  | exception Unix.Unix_error (error, _, _) ->
      Child_status_error (Unix.error_message error)

let kill_and_reap pid =
  (match Unix.kill pid Sys.sigkill with
  | () -> ()
  | exception Unix.Unix_error _ -> ());
  match Unix.waitpid [] pid with
  | _ -> ()
  | exception Unix.Unix_error _ -> ()

let linux_acquire inhibitor =
  let already_running =
    match inhibitor.linux_state with
    | Active { backend; child_pid } -> begin
        match child_status_now child_pid with
        | Child_running -> true
        | Child_exited _ ->
            linux_warn inhibitor
              "Linux sleep inhibitor backend exited unexpectedly; \
               attempting fallback";
            ignore backend;
            false
        | Child_status_error _ ->
            linux_warn inhibitor
              "Failed to query Linux sleep inhibitor backend status; \
               attempting restart";
            false
      end
    | Inactive -> false
  in
  if already_running then ()
  else begin
    inhibitor.linux_state <- Inactive;
    let should_log_backend_failures = not inhibitor.missing_backend_logged in
    let rec try_backends = function
      | [] ->
          if should_log_backend_failures then begin
            linux_warn inhibitor
              "No Linux sleep inhibitor backend is available";
            inhibitor.missing_backend_logged <- true
          end
      | backend :: rest -> begin
          match spawn_linux_backend backend with
          | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
              (* NotFound spawn failures are not warned about. *)
              try_backends rest
          | exception Unix.Unix_error (error, _, _) ->
              if should_log_backend_failures then
                linux_warn inhibitor
                  (Printf.sprintf
                     "Failed to start Linux sleep inhibitor backend: %s"
                     (Unix.error_message error));
              try_backends rest
          | pid -> begin
              match child_status_now pid with
              | Child_running ->
                  inhibitor.linux_state <-
                    Active { backend; child_pid = pid };
                  inhibitor.preferred_backend <- Some backend;
                  inhibitor.missing_backend_logged <- false
              | Child_exited _ ->
                  if should_log_backend_failures then
                    linux_warn inhibitor
                      "Linux sleep inhibitor backend exited immediately";
                  try_backends rest
              | Child_status_error _ ->
                  if should_log_backend_failures then
                    linux_warn inhibitor
                      "Failed to query Linux sleep inhibitor backend \
                       status after spawn";
                  kill_and_reap pid;
                  try_backends rest
            end
        end
    in
    try_backends (linux_backend_order inhibitor.preferred_backend)
  end

let linux_release inhibitor =
  match inhibitor.linux_state with
  | Inactive -> ()
  | Active { child_pid; _ } ->
      inhibitor.linux_state <- Inactive;
      kill_and_reap child_pid

(* Drop for the Linux inhibitor releases. *)
let linux_drop = linux_release

(* ---------- macOS backend (macos.rs + iokit_bindings.rs) ---------- *)

(* Apple exposes this assertion type as a CFSTR macro, so
   bindgen cannot generate a reusable CFStringRef constant. *)
let macos_assertion_type = "PreventUserIdleSystemSleep"

let k_io_return_success = 0
let k_iopm_assertion_level_off = 0
let k_iopm_assertion_level_on = 255

type macos_primitives = {
  iopm_assertion_create_with_name :
    assertion_type:string -> level:int -> name:string -> int * int;
  iopm_assertion_release : int -> int;
}

type macos_sleep_inhibitor = {
  mutable macos_assertion : int option;
  mutable macos_warnings_emitted : string list;
}

let macos_sleep_inhibitor_new () =
  { macos_assertion = None; macos_warnings_emitted = [] }

let macos_acquire primitives inhibitor =
  match inhibitor.macos_assertion with
  | Some _ -> ()
  | None -> begin
      let result, assertion_id =
        primitives.iopm_assertion_create_with_name
          ~assertion_type:macos_assertion_type
          ~level:k_iopm_assertion_level_on ~name:assertion_reason
      in
      if result = k_io_return_success then
        inhibitor.macos_assertion <- Some assertion_id
      else
        inhibitor.macos_warnings_emitted <-
          inhibitor.macos_warnings_emitted
          @ [
              Printf.sprintf
                "Failed to create macOS sleep-prevention assertion \
                 (iokit_error=%d)"
                result;
            ]
    end

(* Release drops the assertion; MacSleepAssertion's Drop calls
   IOPMAssertionRelease exactly once and warns on failure. *)
let macos_release primitives inhibitor =
  match inhibitor.macos_assertion with
  | None -> ()
  | Some assertion_id ->
      inhibitor.macos_assertion <- None;
      let result = primitives.iopm_assertion_release assertion_id in
      if result <> k_io_return_success then
        inhibitor.macos_warnings_emitted <-
          inhibitor.macos_warnings_emitted
          @ [
              Printf.sprintf
                "Failed to release macOS sleep-prevention assertion \
                 (iokit_error=%d)"
                result;
            ]

(* ---------- Windows backend (windows_inhibitor.rs) ---------- *)

(* Match macOS PreventUserIdleSystemSleep: prevent idle system
   sleep without forcing the display to stay on. *)
let windows_request_type = "PowerRequestSystemRequired"
let windows_context_version_name = "POWER_REQUEST_CONTEXT_VERSION"
let windows_context_flags_name = "POWER_REQUEST_CONTEXT_SIMPLE_STRING"

(* REASON_CONTEXT with a NUL-terminated wide simple reason
   string; Windows copies the data before returning. *)
let windows_wide_reason reason =
  let units = ref [] in
  String.iter (fun c -> units := Char.code c :: !units) reason;
  List.rev !units @ [ 0 ]

type windows_primitives = {
  power_create_request : wide_reason:int list -> int option * string;
  power_set_request : handle:int -> request_type:string -> bool * string;
  power_clear_request : handle:int -> request_type:string -> bool;
  close_handle : int -> bool;
}

type windows_power_request = {
  request_handle : int;
  request_type : string;
}

type windows_sleep_inhibitor = {
  mutable windows_request : windows_power_request option;
  mutable windows_warnings_emitted : string list;
}

let windows_sleep_inhibitor_new () =
  { windows_request = None; windows_warnings_emitted = [] }

let windows_new_system_required primitives reason =
  let wide_reason = windows_wide_reason reason in
  match primitives.power_create_request ~wide_reason with
  | None, error -> Error (Printf.sprintf "PowerCreateRequest failed: %s" error)
  | Some handle, _ -> begin
      match
        primitives.power_set_request ~handle
          ~request_type:windows_request_type
      with
      | true, _ -> Ok { request_handle = handle; request_type = windows_request_type }
      | false, error ->
          ignore (primitives.close_handle handle);
          Error (Printf.sprintf "PowerSetRequest failed: %s" error)
    end

let windows_acquire primitives inhibitor =
  match inhibitor.windows_request with
  | Some _ -> ()
  | None -> begin
      match windows_new_system_required primitives assertion_reason with
      | Ok request -> inhibitor.windows_request <- Some request
      | Error error ->
          inhibitor.windows_warnings_emitted <-
            inhibitor.windows_warnings_emitted
            @ [
                Printf.sprintf
                  "Failed to acquire Windows sleep-prevention request: %s"
                  error;
              ]
    end

(* PowerRequest Drop: clear then close, each exactly once,
   warning on failure. *)
let windows_release primitives inhibitor =
  match inhibitor.windows_request with
  | None -> ()
  | Some request ->
      inhibitor.windows_request <- None;
      if
        not
          (primitives.power_clear_request ~handle:request.request_handle
             ~request_type:request.request_type)
      then
        inhibitor.windows_warnings_emitted <-
          inhibitor.windows_warnings_emitted
          @ [ "Failed to clear Windows sleep-prevention request" ];
      if not (primitives.close_handle request.request_handle) then
        inhibitor.windows_warnings_emitted <-
          inhibitor.windows_warnings_emitted
          @ [ "Failed to close Windows sleep-prevention request handle" ]

(* ---------- dummy backend (dummy.rs) ---------- *)

type dummy_sleep_inhibitor = unit

let dummy_sleep_inhibitor_new () : dummy_sleep_inhibitor = ()
let dummy_acquire (_ : dummy_sleep_inhibitor) = ()
let dummy_release (_ : dummy_sleep_inhibitor) = ()

(* ---------- facade (lib.rs SleepInhibitor) ---------- *)

type platform_inhibitor =
  | Linux_inhibitor of linux_sleep_inhibitor
  | Macos_inhibitor of macos_sleep_inhibitor * macos_primitives
  | Windows_inhibitor of windows_sleep_inhibitor * windows_primitives
  | Dummy_inhibitor of dummy_sleep_inhibitor

type sleep_inhibitor = {
  mutable enabled : bool;
  mutable turn_running : bool;
  platform_inhibitor : platform_inhibitor;
}

let platform_acquire = function
  | Linux_inhibitor inhibitor -> linux_acquire inhibitor
  | Macos_inhibitor (inhibitor, primitives) ->
      macos_acquire primitives inhibitor
  | Windows_inhibitor (inhibitor, primitives) ->
      windows_acquire primitives inhibitor
  | Dummy_inhibitor inhibitor -> dummy_acquire inhibitor

let platform_release = function
  | Linux_inhibitor inhibitor -> linux_release inhibitor
  | Macos_inhibitor (inhibitor, primitives) ->
      macos_release primitives inhibitor
  | Windows_inhibitor (inhibitor, primitives) ->
      windows_release primitives inhibitor
  | Dummy_inhibitor inhibitor -> dummy_release inhibitor

let sleep_inhibitor_with_platform enabled platform_inhibitor =
  { enabled; turn_running = false; platform_inhibitor }

(* The Linux record: this machine's backend selection. *)
let sleep_inhibitor_new enabled =
  sleep_inhibitor_with_platform enabled
    (Linux_inhibitor (linux_sleep_inhibitor_new ()))

(* Update the active turn state; a disabled inhibitor always
   releases, an enabled one acquires while a turn runs and
   releases when it stops. The requested state is recorded
   either way. *)
let set_turn_running inhibitor turn_running =
  inhibitor.turn_running <- turn_running;
  if not inhibitor.enabled then platform_release inhibitor.platform_inhibitor
  else if turn_running then platform_acquire inhibitor.platform_inhibitor
  else platform_release inhibitor.platform_inhibitor

let is_turn_running inhibitor = inhibitor.turn_running

(* ---------- precision checks (registered, not executed) ---------- *)

let sleep_inhibitor_checks =
  [
    ( "platform selection arms",
      platform_of_target_os "linux" = Linux
      && platform_of_target_os "macos" = Macos
      && platform_of_target_os "windows" = Windows
      && platform_of_target_os "freebsd" = Other_platform
      && platform_backend_module Other_platform = "dummy" );
    ( "systemd argv verbatim",
      linux_backend_program Systemd_inhibit = "systemd-inhibit"
      && linux_backend_args Systemd_inhibit
         = [
             "--what=idle";
             "--mode=block";
             "--who";
             "codex";
             "--why";
             assertion_reason;
             "--";
             "sleep";
             "2147483647";
           ] );
    ( "gnome argv verbatim",
      linux_backend_args Gnome_session_inhibit
      = [
          "--inhibit";
          "idle";
          "--reason";
          assertion_reason;
          "sleep";
          "2147483647";
        ] );
    ( "backend order prefers previous success",
      linux_backend_order None
      = [ Systemd_inhibit; Gnome_session_inhibit ]
      && linux_backend_order (Some Gnome_session_inhibit)
         = [ Gnome_session_inhibit; Systemd_inhibit ] );
    ( "parent death signal plan",
      let plan = parent_death_signal_plan 4242 in
      parent_death_signal_action plan 4242 = None
      && parent_death_signal_action plan 1 = Some "SIGTERM" );
    ( "child exited is invalid input only",
      child_exited Invalid_input
      && not (child_exited Not_found)
      && not (child_exited (Other_io_error "x")) );
    ( "acquire decision running child is no-op",
      acquire_decision_of None (Some Child_running) = Already_active
      && acquire_decision_of (Some Gnome_session_inhibit)
           (Some (Child_exited "exit 1"))
         = Restart_backends [ Gnome_session_inhibit; Systemd_inhibit ] );
    ( "spawn step not-found never warns",
      spawn_step_of true (Spawn_failed Not_found)
      = Try_next_backend { warn = false; kill_and_reap = false }
      && spawn_step_of true Spawn_running = Become_active
      && spawn_step_of false (Spawn_exited_immediately "exit 1")
         = Try_next_backend { warn = false; kill_and_reap = false }
      && spawn_step_of true (Spawn_status_error "boom")
         = Try_next_backend { warn = true; kill_and_reap = true } );
    ( "macos assertion constants",
      macos_assertion_type = "PreventUserIdleSystemSleep"
      && k_iopm_assertion_level_on = 255
      && k_iopm_assertion_level_off = 0
      && k_io_return_success = 0 );
    ( "macos acquire idempotent and release once",
      let creates = ref 0 in
      let releases = ref 0 in
      let primitives =
        {
          iopm_assertion_create_with_name =
            (fun ~assertion_type:_ ~level:_ ~name:_ ->
              incr creates;
              (0, 77));
          iopm_assertion_release =
            (fun _ ->
              incr releases;
              0);
        }
      in
      let inhibitor = macos_sleep_inhibitor_new () in
      macos_acquire primitives inhibitor;
      macos_acquire primitives inhibitor;
      macos_release primitives inhibitor;
      macos_release primitives inhibitor;
      !creates = 1 && !releases = 1 );
    ( "macos create failure warns and stays inactive",
      let primitives =
        {
          iopm_assertion_create_with_name =
            (fun ~assertion_type:_ ~level:_ ~name:_ -> (-536870212, 0));
          iopm_assertion_release = (fun _ -> 0);
        }
      in
      let inhibitor = macos_sleep_inhibitor_new () in
      macos_acquire primitives inhibitor;
      inhibitor.macos_assertion = None
      && List.length inhibitor.macos_warnings_emitted = 1 );
    ( "windows wide reason nul terminated",
      windows_wide_reason "ab" = [ 97; 98; 0 ]
      && windows_request_type = "PowerRequestSystemRequired" );
    ( "windows set failure closes handle",
      let closes = ref 0 in
      let primitives =
        {
          power_create_request = (fun ~wide_reason:_ -> (Some 9, ""));
          power_set_request =
            (fun ~handle:_ ~request_type:_ -> (false, "denied"));
          power_clear_request = (fun ~handle:_ ~request_type:_ -> true);
          close_handle =
            (fun _ ->
              incr closes;
              true);
        }
      in
      windows_new_system_required primitives assertion_reason
      = Error "PowerSetRequest failed: denied"
      && !closes = 1 );
    ( "windows create failure wording",
      let primitives =
        {
          power_create_request = (fun ~wide_reason:_ -> (None, "nope"));
          power_set_request =
            (fun ~handle:_ ~request_type:_ -> (true, ""));
          power_clear_request = (fun ~handle:_ ~request_type:_ -> true);
          close_handle = (fun _ -> true);
        }
      in
      windows_new_system_required primitives assertion_reason
      = Error "PowerCreateRequest failed: nope" );
    ( "facade disabled releases but records state",
      let inhibitor =
        sleep_inhibitor_with_platform false
          (Dummy_inhibitor (dummy_sleep_inhibitor_new ()))
      in
      set_turn_running inhibitor true;
      is_turn_running inhibitor
      && (set_turn_running inhibitor false;
          not (is_turn_running inhibitor)) );
    ( "facade toggles repeatedly",
      let inhibitor =
        sleep_inhibitor_with_platform true
          (Dummy_inhibitor (dummy_sleep_inhibitor_new ()))
      in
      set_turn_running inhibitor true;
      set_turn_running inhibitor true;
      set_turn_running inhibitor true;
      set_turn_running inhibitor false;
      not (is_turn_running inhibitor) );
    ( "linux warnings catalogue complete",
      List.length linux_warnings = 10
      && List.mem "No Linux sleep inhibitor backend is available"
           linux_warnings );
  ]

let sleep_inhibitor_checks_pass =
  List.for_all (fun (_, ok) -> ok) sleep_inhibitor_checks

let sleep_inhibitor_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    sleep_inhibitor_checks
